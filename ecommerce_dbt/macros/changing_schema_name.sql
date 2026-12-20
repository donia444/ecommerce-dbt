--to change the name of the schema 
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custome_schema is none -%}
        {{target.schema}}
    {%- else -%}
        {{custom_schema_name | trim}}
    {%- endif -%}        
{%- endmacro %}
