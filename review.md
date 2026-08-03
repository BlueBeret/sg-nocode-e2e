# Review: sensitive handling and validation stripping

Reproduction cases for the review of commit `bcd513e` on
`variables-to-jsonschema-lambda`, branch `feat/add-complex-field-support`.

Every variable in `variables.tf` is valid Terraform and parses with
python-hcl2 7.3.1. The generator still produces a uiSchema that rjsf cannot
render, or that drops the sensitive marking without saying so.

Generate with `complexFields: "structured"` and compare against the tables
below.

## Finding 1: sensitive lands on a container

`recommendation.py:100-102` applies `ui:widget: "password"` whenever
`sensitive = true`, with no check on the property type. The consequence splits
by JSON Schema type.

| Variable | Terraform type | Emitted uiSchema | Result |
|---|---|---|---|
| `cfg` | `object({host,port})` | `{"ui:order":["host","port","*"],"ui:widget":"password"}` | rjsf picks `ObjectField` by schema type and never reads `ui:widget`, so masking is silently lost and the value renders in clear text |
| `labels` | `map(string)` | `{"ui:widget":"password"}` | same silent loss |
| `tags` | `list(string)` | `{"ui:widget":"password"}` | rjsf `ArrayField` does read `ui:widget` and resolves it through `getWidget`, where `password` is absent from the array widget map, so it throws |
| `ports` | `set(number)` | `{"ui:widget":"password"}` | same throw |

The array cases are the render failure. The object and map cases are the
quieter bug: a variable the author marked sensitive is displayed.

Fix: gate the widget on the property being a scalar.

## Finding 2: orphaned textarea options on a sensitive raw field

`blob` is `type = any`, so it takes the raw field fallback at
`recommendation.py:91` and gets `RAW_FIELD_UI_SCHEMA`. The sensitive branch then
overwrites `ui:widget` but leaves `ui:options` behind:

```json
"blob": { "ui:widget": "password", "ui:options": { "rows": 5 } }
```

`rows: 5` has no textarea left to apply to. `blob` is also still listed in
`complexFieldIds`, so the frontend expects raw JSON in a textarea while the
widget is a masked single line input.

Gating on the schema type alone does not fix this one. The fallback sets
`prop_schema = {"type": "string"}`, so `blob` passes a scalar check. The gate
also has to skip variables that took the fallback.

## Finding 3: the brace scanner is not string aware

`_strip_validation_blocks` in `onboarding.py:139-151` counts `{` and `}` without
tracking string literals. A brace inside `error_message` misaligns the count: a
stray `}` cuts the block early and leaves garbage behind, a stray `{` overshoots
and swallows the variable's own closing brace.

`prefix` carries such a block. It is inert here, and that is the point: the
fallback only runs after `hcl2.loads` raises, and 7.3.1 parses ternaries,
heredocs, `for` expressions, `%{}` directives, and braces inside strings. When
the corruption does happen the corrupted text also fails to parse, so the caller
raises `ErrorParsingTFConfig` either way. The user visible outcome is the same
400 with a misleading message, not silently wrong variables.

Low priority, worth a follow up.

## Finding 4: not reproducible from Terraform

`test_recovers_variables_around_a_broken_validation_block` in
`src/unit/test_onboarding.py` claims to cover the recovery path. hcl2 7.3.1
parses its heredoc fixture on the first try, so `_strip_validation_blocks` is
called zero times and the test asserts the happy path while passing green. It
is the safety net for Finding 3 and currently verifies nothing.

This is a unit test defect with no `.tf` representation, listed here so the set
of four findings stays together.
