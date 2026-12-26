{#
    Use the custom schema name as is (e.g. "staging", "marts", "seeds")
    instead of dbt's default "<target_schema>_<custom_schema>" (e.g. "main_staging").
    Models without a custom schema go to the target schema ("main").
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
