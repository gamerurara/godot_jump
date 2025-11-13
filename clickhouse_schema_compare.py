#!/usr/bin/env python3
"""ClickHouse table schema comparison tool.

This script compares ClickHouse CREATE TABLE statements located under two
directories ("saas" and "local" by default) and produces an Excel report that
highlights schema differences between the two environments.

Usage:
    python clickhouse_schema_compare.py --saas-dir ./saas --local-dir ./local \
        --output ./clickhouse_schema_diff.xlsx

The generated Excel workbook contains the following sheets:
    * 字段差异 (Field Differences)
    * 索引差异 (Index Differences)
    * 缺失表 (Missing Tables)
    * 字段详情 (Field Details)

The script focuses on extracting column definitions, indexes, and specially
handles the `rowLogAlias` column to extract any field references inside its
ALIAS expression.
"""
from __future__ import annotations

import argparse
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Sequence, Tuple

try:
    from openpyxl import Workbook
except ImportError as exc:
    raise SystemExit("请先安装 openpyxl 库：pip install openpyxl") from exc


RESERVED_COLUMN_KEYWORDS = [
    "DEFAULT",
    "MATERIALIZED",
    "ALIAS",
    "CODEC",
    "TTL",
    "COMMENT",
    "AFTER",
    "SETTINGS",
]


@dataclass
class ColumnDefinition:
    name: str
    type: str
    alias_expression: Optional[str] = None
    alias_fields: Sequence[str] = field(default_factory=list)


@dataclass
class IndexDefinition:
    name: str
    expression: str
    index_type: Optional[str] = None
    granularity: Optional[str] = None

    def as_display_string(self) -> str:
        parts: List[str] = []
        if self.expression:
            parts.append(self.expression.strip())
        if self.index_type:
            parts.append(f"TYPE {self.index_type.strip()}")
        if self.granularity:
            parts.append(f"GRANULARITY {self.granularity.strip()}")
        return " ".join(parts)

    def signature(self) -> Tuple[str, str, str]:
        norm_expression = normalize_whitespace(self.expression)
        norm_type = normalize_whitespace(self.index_type or "")
        norm_granularity = normalize_whitespace(self.granularity or "")
        return (norm_expression.lower(), norm_type.lower(), norm_granularity.lower())


@dataclass
class TableSchema:
    name: str
    columns: Dict[str, ColumnDefinition] = field(default_factory=dict)
    indexes: Dict[str, IndexDefinition] = field(default_factory=dict)
    row_log_alias_fields: Sequence[str] = field(default_factory=list)


def normalize_whitespace(value: str) -> str:
    return re.sub(r"\s+", " ", value.strip()) if value else ""


def normalize_type(value: str) -> str:
    value = normalize_whitespace(value)
    # Remove spaces around parentheses to improve comparison robustness.
    value = re.sub(r"\s*\(\s*", "(", value)
    value = re.sub(r"\s*\)\s*", ")", value)
    return value.lower()


def is_identifier_char(ch: str) -> bool:
    return ch.isalnum() or ch == "_"


def strip_sql_comments(sql: str) -> str:
    """Remove SQL comments (both -- and /**/) from the source string."""
    # Remove single-line comments.
    sql = re.sub(r"--.*?(?=\n|$)", "", sql)
    # Remove multi-line comments.
    sql = re.sub(r"/\*.*?\*/", "", sql, flags=re.DOTALL)
    return sql


def extract_create_table_statements(sql: str) -> List[str]:
    cleaned = strip_sql_comments(sql)
    statements: List[str] = []
    pattern = re.compile(r"CREATE\s+TABLE", re.IGNORECASE)
    for match in pattern.finditer(cleaned):
        start = match.start()
        end = find_statement_end(cleaned, start)
        statement = cleaned[start:end].strip().rstrip(";").strip()
        if statement:
            statements.append(statement)
    return statements


def find_statement_end(sql: str, start: int) -> int:
    in_single = False
    in_double = False
    in_backtick = False
    paren_depth = 0
    i = start
    while i < len(sql):
        ch = sql[i]
        if ch == "'" and not in_double and not in_backtick:
            if not is_escaped(sql, i):
                in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            if not is_escaped(sql, i):
                in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            if not is_escaped(sql, i):
                in_backtick = not in_backtick
        elif not (in_single or in_double or in_backtick):
            if ch == "(":
                paren_depth += 1
            elif ch == ")" and paren_depth > 0:
                paren_depth -= 1
            elif ch == ";" and paren_depth == 0:
                return i + 1
        i += 1
    return len(sql)


def is_escaped(text: str, index: int) -> bool:
    backslash_count = 0
    i = index - 1
    while i >= 0 and text[i] == "\\":
        backslash_count += 1
        i -= 1
    return backslash_count % 2 == 1


def parse_create_table(statement: str) -> Optional[TableSchema]:
    match = re.search(
        r"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?([`\"]?[\w\.]+[`\"]?)",
        statement,
        flags=re.IGNORECASE,
    )
    if not match:
        return None

    raw_table_name = match.group(1).strip()
    table_name = strip_identifier_quotes(raw_table_name)

    open_paren_index = statement.find("(", match.end())
    if open_paren_index == -1:
        return None

    columns_section, _ = extract_parenthesized_content(
        statement, open_paren_index
    )

    definitions = split_definitions(columns_section)

    columns: Dict[str, ColumnDefinition] = {}
    indexes: Dict[str, IndexDefinition] = {}
    row_log_alias_fields: Sequence[str] = []

    for definition in definitions:
        if not definition:
            continue
        upper_def = definition.lstrip().upper()
        if upper_def.startswith("INDEX "):
            index = parse_index_definition(definition)
            if index:
                indexes[index.name] = index
            continue
        column = parse_column_definition(definition)
        if not column:
            continue
        columns[column.name] = column
        if column.name == "rowLogAlias":
            row_log_alias_fields = column.alias_fields

    return TableSchema(
        name=table_name,
        columns=columns,
        indexes=indexes,
        row_log_alias_fields=row_log_alias_fields,
    )


def strip_identifier_quotes(identifier: str) -> str:
    identifier = identifier.strip()
    if identifier.startswith("`") and identifier.endswith("`"):
        return identifier[1:-1]
    if identifier.startswith('"') and identifier.endswith('"'):
        return identifier[1:-1]
    return identifier


def extract_parenthesized_content(text: str, open_paren_index: int) -> Tuple[str, int]:
    depth = 0
    in_single = False
    in_double = False
    in_backtick = False
    content_chars: List[str] = []

    for i in range(open_paren_index, len(text)):
        ch = text[i]
        if i == open_paren_index:
            depth = 1
            continue
        if ch == "'" and not in_double and not in_backtick:
            if not is_escaped(text, i):
                in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            if not is_escaped(text, i):
                in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            if not is_escaped(text, i):
                in_backtick = not in_backtick
        elif not (in_single or in_double or in_backtick):
            if ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    return ("".join(content_chars), i + 1)
        content_chars.append(ch)
    raise ValueError("Unbalanced parentheses while parsing CREATE TABLE definition")


def split_definitions(section: str) -> List[str]:
    definitions: List[str] = []
    current: List[str] = []
    depth_paren = 0
    depth_bracket = 0
    in_single = False
    in_double = False
    in_backtick = False

    for idx, ch in enumerate(section):
        if ch == "'" and not in_double and not in_backtick:
            if not is_escaped(section, idx):
                in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            if not is_escaped(section, idx):
                in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            if not is_escaped(section, idx):
                in_backtick = not in_backtick

        if in_single or in_double or in_backtick:
            current.append(ch)
            continue

        if ch == "(":
            depth_paren += 1
        elif ch == ")" and depth_paren > 0:
            depth_paren -= 1
        elif ch == "[":
            depth_bracket += 1
        elif ch == "]" and depth_bracket > 0:
            depth_bracket -= 1

        if ch == "," and depth_paren == 0 and depth_bracket == 0:
            definition = "".join(current).strip()
            if definition:
                definitions.append(definition)
            current = []
        else:
            current.append(ch)

    final_def = "".join(current).strip()
    if final_def:
        definitions.append(final_def)
    return definitions


def parse_column_definition(definition: str) -> Optional[ColumnDefinition]:
    identifier, remainder = extract_identifier(definition)
    if not identifier:
        return None
    remainder = remainder.lstrip()
    if not remainder:
        return ColumnDefinition(name=identifier, type="")

    type_end = find_keyword_position(remainder, RESERVED_COLUMN_KEYWORDS)
    column_type = remainder[:type_end].strip()
    tail = remainder[type_end:].lstrip()

    alias_expression: Optional[str] = None
    alias_fields: Sequence[str] = []

    if tail.upper().startswith("ALIAS"):
        alias_body = tail[5:].lstrip()
        next_keyword_pos = find_keyword_position(
            alias_body, [kw for kw in RESERVED_COLUMN_KEYWORDS if kw != "ALIAS"]
        )
        alias_expression = alias_body[:next_keyword_pos].strip()
        tail = alias_body[next_keyword_pos:].lstrip()
        if identifier == "rowLogAlias":
            alias_fields = extract_row_log_alias_fields(alias_expression)
    elif identifier == "rowLogAlias":
        alias_fields = []

    return ColumnDefinition(
        name=identifier,
        type=column_type,
        alias_expression=alias_expression,
        alias_fields=alias_fields,
    )


def extract_identifier(definition: str) -> Tuple[Optional[str], str]:
    definition = definition.lstrip()
    if not definition:
        return None, ""
    if definition[0] in {'"', "`", "'"}:
        quote = definition[0]
        closing_index = definition.find(quote, 1)
        if closing_index == -1:
            return None, ""
        identifier = definition[1:closing_index]
        remainder = definition[closing_index + 1 :]
        return identifier, remainder
    match = re.match(r"([A-Za-z_][A-Za-z0-9_]*)(.*)", definition)
    if not match:
        return None, ""
    identifier = match.group(1)
    remainder = match.group(2)
    return identifier, remainder


def find_keyword_position(text: str, keywords: Sequence[str]) -> int:
    if not text:
        return 0
    upper_text = text.upper()
    depth_paren = 0
    depth_bracket = 0
    in_single = False
    in_double = False
    in_backtick = False
    i = 0
    while i < len(text):
        ch = text[i]
        if ch == "'" and not in_double and not in_backtick:
            if not is_escaped(text, i):
                in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            if not is_escaped(text, i):
                in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            if not is_escaped(text, i):
                in_backtick = not in_backtick
        elif not (in_single or in_double or in_backtick):
            if ch == "(":
                depth_paren += 1
            elif ch == ")" and depth_paren > 0:
                depth_paren -= 1
            elif ch == "[":
                depth_bracket += 1
            elif ch == "]" and depth_bracket > 0:
                depth_bracket -= 1
            elif depth_paren == 0 and depth_bracket == 0:
                for keyword in keywords:
                    kw_len = len(keyword)
                    if upper_text.startswith(keyword, i):
                        before = text[i - 1] if i > 0 else " "
                        after = text[i + kw_len] if i + kw_len < len(text) else " "
                        if not is_identifier_char(before) and not is_identifier_char(after):
                            return i
        i += 1
    return len(text)


def parse_index_definition(definition: str) -> Optional[IndexDefinition]:
    remainder = definition.strip()[len("INDEX") :].lstrip()
    name, remainder = extract_identifier(remainder)
    if not name:
        return None
    remainder = remainder.lstrip()
    if not remainder:
        return IndexDefinition(name=name, expression="")

    type_pos = find_keyword_position(remainder, ["TYPE"])
    if type_pos >= len(remainder):
        expression = remainder.strip()
        return IndexDefinition(name=name, expression=expression)

    expression = remainder[:type_pos].strip()
    rest = remainder[type_pos + len("TYPE") :].lstrip()

    granularity_pos = find_keyword_position(rest, ["GRANULARITY"])
    index_type = rest[:granularity_pos].strip()
    granularity = None
    tail = rest[granularity_pos:].lstrip()
    if tail.upper().startswith("GRANULARITY"):
        value_part = tail[len("GRANULARITY") :].strip()
        granularity_match = re.match(r"([^\s]+)", value_part)
        if granularity_match:
            granularity = granularity_match.group(1)
    return IndexDefinition(
        name=name,
        expression=expression,
        index_type=index_type if index_type else None,
        granularity=granularity,
    )


def extract_row_log_alias_fields(alias_expression: Optional[str]) -> Sequence[str]:
    if not alias_expression:
        return [""]
    open_bracket_index = find_next_character(alias_expression, "[")
    if open_bracket_index == -1:
        return []
    close_bracket_index = find_matching_bracket(alias_expression, open_bracket_index)
    if close_bracket_index == -1:
        return []
    content = alias_expression[open_bracket_index + 1 : close_bracket_index]
    if not content.strip():
        return [""]
    items = split_by_comma(content)
    return [item.strip() for item in items if item.strip()]


def find_matching_bracket(text: str, open_index: int) -> int:
    depth = 0
    in_single = False
    in_double = False
    in_backtick = False
    for i in range(open_index, len(text)):
        ch = text[i]
        if ch == "'" and not in_double and not in_backtick:
            if not is_escaped(text, i):
                in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            if not is_escaped(text, i):
                in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            if not is_escaped(text, i):
                in_backtick = not in_backtick
        elif not (in_single or in_double or in_backtick):
            if ch == "[":
                depth += 1
            elif ch == "]":
                depth -= 1
                if depth == 0:
                    return i
    return -1


def find_next_character(text: str, target: str) -> int:
    in_single = False
    in_double = False
    in_backtick = False
    for i, ch in enumerate(text):
        if ch == "'" and not in_double and not in_backtick:
            if not is_escaped(text, i):
                in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            if not is_escaped(text, i):
                in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            if not is_escaped(text, i):
                in_backtick = not in_backtick
        elif not (in_single or in_double or in_backtick):
            if ch == target:
                return i
    return -1


def split_by_comma(text: str) -> List[str]:
    parts: List[str] = []
    current: List[str] = []
    depth_paren = 0
    depth_bracket = 0
    in_single = False
    in_double = False
    in_backtick = False

    for i, ch in enumerate(text):
        if ch == "'" and not in_double and not in_backtick:
            if not is_escaped(text, i):
                in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            if not is_escaped(text, i):
                in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            if not is_escaped(text, i):
                in_backtick = not in_backtick
        elif not (in_single or in_double or in_backtick):
            if ch == "(":
                depth_paren += 1
            elif ch == ")" and depth_paren > 0:
                depth_paren -= 1
            elif ch == "[":
                depth_bracket += 1
            elif ch == "]" and depth_bracket > 0:
                depth_bracket -= 1
            elif ch == "," and depth_paren == 0 and depth_bracket == 0:
                parts.append("".join(current))
                current = []
                continue
        current.append(ch)
    parts.append("".join(current))
    return parts


def collect_table_schemas(sql_dir: Path) -> Dict[str, TableSchema]:
    schemas: Dict[str, TableSchema] = {}
    for sql_file in sorted(sql_dir.rglob("*.sql")):
        content = sql_file.read_text(encoding="utf-8")
        statements = extract_create_table_statements(content)
        for statement in statements:
            schema = parse_create_table(statement)
            if schema:
                schemas[schema.name] = schema
    return schemas


def compare_schemas(
    saas_schemas: Dict[str, TableSchema],
    local_schemas: Dict[str, TableSchema],
) -> Tuple[List[List[str]], List[List[str]], List[List[str]], List[List[str]]]:
    table_names = sorted(set(saas_schemas) | set(local_schemas))
    field_diff_rows: List[List[str]] = []
    index_diff_rows: List[List[str]] = []
    missing_table_rows: List[List[str]] = []
    field_detail_rows: List[List[str]] = []

    for env, schemas in (("saas", saas_schemas), ("local", local_schemas)):
        for table_name, schema in schemas.items():
            for column in schema.columns.values():
                alias_fields = (
                    ", ".join(schema.row_log_alias_fields)
                    if column.name == "rowLogAlias" and schema.row_log_alias_fields
                    else ""
                )
                field_detail_rows.append(
                    [env, table_name, column.name, column.type, alias_fields]
                )

    for table_name in table_names:
        saas_schema = saas_schemas.get(table_name)
        local_schema = local_schemas.get(table_name)

        if saas_schema and not local_schema:
            alias = ", ".join(saas_schema.row_log_alias_fields)
            missing_table_rows.append([table_name, "saas", alias])
            continue
        if local_schema and not saas_schema:
            alias = ", ".join(local_schema.row_log_alias_fields)
            missing_table_rows.append([table_name, "local", alias])
            continue
        if not saas_schema or not local_schema:
            continue

        saas_columns = saas_schema.columns
        local_columns = local_schema.columns
        column_names = sorted(set(saas_columns) | set(local_columns))
        for column_name in column_names:
            saas_column = saas_columns.get(column_name)
            local_column = local_columns.get(column_name)
            if saas_column and not local_column:
                field_diff_rows.append(
                    [
                        table_name,
                        column_name,
                        saas_column.type,
                        "",
                        "字段在local缺失",
                    ]
                )
            elif local_column and not saas_column:
                field_diff_rows.append(
                    [
                        table_name,
                        column_name,
                        "",
                        local_column.type,
                        "字段在saas缺失",
                    ]
                )
            elif saas_column and local_column:
                if normalize_type(saas_column.type) != normalize_type(local_column.type):
                    field_diff_rows.append(
                        [
                            table_name,
                            column_name,
                            saas_column.type,
                            local_column.type,
                            "字段类型不同",
                        ]
                    )

        saas_indexes = saas_schema.indexes
        local_indexes = local_schema.indexes
        index_names = sorted(set(saas_indexes) | set(local_indexes))
        for index_name in index_names:
            saas_index = saas_indexes.get(index_name)
            local_index = local_indexes.get(index_name)
            if saas_index and not local_index:
                index_diff_rows.append(
                    [
                        table_name,
                        index_name,
                        saas_index.as_display_string(),
                        "",
                        "索引在local缺失",
                    ]
                )
            elif local_index and not saas_index:
                index_diff_rows.append(
                    [
                        table_name,
                        index_name,
                        "",
                        local_index.as_display_string(),
                        "索引在saas缺失",
                    ]
                )
            elif saas_index and local_index:
                if saas_index.signature() != local_index.signature():
                    index_diff_rows.append(
                        [
                            table_name,
                            index_name,
                            saas_index.as_display_string(),
                            local_index.as_display_string(),
                            "索引定义不同",
                        ]
                    )

    field_detail_rows.sort(key=lambda row: (row[0], row[1], row[2]))
    return field_diff_rows, index_diff_rows, missing_table_rows, field_detail_rows


def write_excel_report(
    output_path: Path,
    field_diff_rows: List[List[str]],
    index_diff_rows: List[List[str]],
    missing_table_rows: List[List[str]],
    field_detail_rows: List[List[str]],
) -> None:
    workbook = Workbook()
    workbook.remove(workbook.active)

    write_sheet(
        workbook,
        "字段差异",
        ["表名", "字段名", "saas类型", "local类型", "差异说明"],
        field_diff_rows,
    )
    write_sheet(
        workbook,
        "索引差异",
        ["表名", "索引名", "saas定义", "local定义", "差异说明"],
        index_diff_rows,
    )
    write_sheet(
        workbook,
        "缺失表",
        ["表名", "所在环境", "rowLogAlias字段"],
        missing_table_rows,
    )
    write_sheet(
        workbook,
        "字段详情",
        ["环境", "表名", "字段名", "字段类型", "rowLogAlias字段"],
        field_detail_rows,
    )

    output_path.parent.mkdir(parents=True, exist_ok=True)
    workbook.save(output_path)


def write_sheet(
    workbook: Workbook, sheet_name: str, headers: Sequence[str], rows: Iterable[Sequence[str]]
) -> None:
    worksheet = workbook.create_sheet(title=sheet_name)
    worksheet.append(list(headers))
    for row in rows:
        worksheet.append(list(row))


def main() -> None:
    parser = argparse.ArgumentParser(description="Compare ClickHouse table schemas")
    parser.add_argument(
        "--saas-dir",
        type=Path,
        required=True,
        help="Path to the directory containing saas SQL files",
    )
    parser.add_argument(
        "--local-dir",
        type=Path,
        required=True,
        help="Path to the directory containing local SQL files",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("clickhouse_schema_diff.xlsx"),
        help="Path to the generated Excel file",
    )

    args = parser.parse_args()

    if not args.saas_dir.is_dir():
        raise SystemExit(f"saas目录不存在: {args.saas_dir}")
    if not args.local_dir.is_dir():
        raise SystemExit(f"local目录不存在: {args.local_dir}")

    saas_schemas = collect_table_schemas(args.saas_dir)
    local_schemas = collect_table_schemas(args.local_dir)

    (
        field_diff_rows,
        index_diff_rows,
        missing_table_rows,
        field_detail_rows,
    ) = compare_schemas(saas_schemas, local_schemas)

    write_excel_report(
        args.output,
        field_diff_rows,
        index_diff_rows,
        missing_table_rows,
        field_detail_rows,
    )

    print(f"差异报告已生成: {args.output}")


if __name__ == "__main__":
    main()
