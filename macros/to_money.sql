{# Text to decimal(10,2), without going through float.
   A few source values are float noise around zero, like 4.440892E-16.
   They cannot be cast to decimal, so E-10 and smaller becomes 0.
   Any other bad value still fails the run. #}
{% macro to_money(column) -%}
    case
        when {{ column }} like '%E-[1-9][0-9]' then cast(0 as decimal(10, 2))
        else cast({{ column }} as decimal(10, 2))
    end
{%- endmacro %}
