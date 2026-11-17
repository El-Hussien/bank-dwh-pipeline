{# Build a DATE from year/month/day integer expressions, or NULL if the combination
   is not a real calendar date (e.g. 31 February). Nested CASE guarantees the
   range checks run before make_date, so bad data can never raise an error. #}
{% macro safe_date(y, m, d) -%}
(case when {{ m }} between 1 and 12 and {{ d }} between 1 and 31 then
    case when extract(month from make_date({{ y }}, {{ m }}, 1) + ({{ d }} - 1)) = {{ m }}
         then make_date({{ y }}, {{ m }}, 1) + ({{ d }} - 1)
    end
end)
{%- endmacro %}

{# Berka dates are YYMMDD text (card.issued has a trailing ' 00:00:00').
   All Berka years fall in the 1900s. #}
{% macro yymmdd_to_date(col) -%}
(case when {{ col }} ~ '^[0-9]{6}( |$)' then
    {{ safe_date(
        '1900 + substr(' ~ col ~ ', 1, 2)::int',
        'substr(' ~ col ~ ', 3, 2)::int',
        'substr(' ~ col ~ ', 5, 2)::int') }}
end)
{%- endmacro %}
