# Code review: structured JSON Schema for complex Terraform variable types

Branch under review: `feat/add-complex-field-support` in `variables-to-jsonschema-lambda`,
commit `b3163d0`.

This branch (`failing-review`) is the proof. Every variable in `variables.tf` is
valid Terraform. `terraform validate` accepts the module. The structured schema
generator still emits a JSON Schema that rjsf cannot render, or that contradicts
itself.

## How to reproduce

```bash
curl -X POST <lambda-url> -d '{
  "tfCode": "<contents of variables.tf>",
  "return": ["sg-nocode"],
  "ownerOrg": "/orgs/demo-org",
  "complexFields": "structured"
}'
```

Or open the `failing-review` revision of `demo-org/sg-nocode-e2e` in the
dashboard and select the Form Preview tab.

All output blocks below are the real response, not an example.

---

## Finding 1: `any` inside a container makes the field uneditable

`src/providers/terraform_opentofu/schema_mapper.py:68`

`_container` drops the child key when the element schema is empty. The element
schema is empty only for `any`. The result is a container with no child
definition.

| Terraform | Generated schema | What rjsf does |
|---|---|---|
| `map(any)` | `{"type": "object"}` | Renders an object with zero fields and no Add button |
| `list(any)` | `{"type": "array"}` | Renders `UnsupportedField`, reason "Missing items definition" |
| `object({ extra = optional(any) })` | `{"properties": {"extra": {}}}` | Renders `UnsupportedField`, the property has no type |

The user cannot enter a value. Before this branch these variables were
textareas that accepted arbitrary JSON, so this is a regression.

`map(any)` is common. The AWS VPC module uses it, and the vendored fixture in
this branch hits it twice:

- `vpc_variables.tf:133`, `vpc_block_public_access_exclusions`
- `vpc_variables.tf:1273`, `customer_gateways`, where the inner `map(any)`
  produces `customer_gateways.additionalProperties = {"type": "object"}`

Suggested fix: emit `additionalProperties: true` and `items: {}` for `any`, or
fall back to the textarea when a container holds a bare `any`.

## Finding 2: the default contradicts the type the mapper derived

`src/providers/terraform_opentofu/recommendation.py:135`

The loop copies the raw HCL default into the property schema. It never checks
the default against the type that `type_to_schema` just produced. Terraform
converts a default to the declared type. This generator does not.

```jsonc
"retention_days":     { "type": "number",  "default": "30"   }  // type = number, default = "30"
"enable_logging":     { "type": "boolean", "default": "true" }  // type = bool,   default = "true"
"encryption_config":  { "type": "string",  "default": {}     }  // no type, object default
```

`encryption_config` is the worst case. It has no `type` attribute, so it falls
back to the textarea widget, and the textarea receives a dict. This exact
variable is in the eks fixture that this branch vendors.

An array property with a non-array default is the same defect and is more
severe: rjsf `ArrayField` calls `.map` on the value and throws.

In legacy mode every property was `"string"`, so the mismatch was inert. Typed
properties make it live.

## Finding 3: parse failures degrade with no log

`src/providers/terraform_opentofu/schema_mapper.py:106`

`except TypeParseError: return None` discards an exception that names the exact
character position of the failure. The structured branch never calls `logger`.
The legacy branch it replaced logged twice, once at info and once at error.

Three valid Terraform declarations in this branch fall back silently:

| Variable | Why the parser fails |
|---|---|
| `greeting_config` | escaped quotes in an optional default, `optional(string, "say \"hi\"")` |
| `scaling` | hcl2 renders `1e3` as the interpolation `${1e3}` |
| `zone_config` | hcl2 strips the quotes from a list default, giving `[a, b]` |

Each one becomes a textarea. Nothing in CloudWatch says why. An operator cannot
tell a fallback from a supported type without running the parser locally.

## Finding 4: `complexFields` is validated nowhere

`src/providers/terraform_opentofu/recommendation.py:38`

`app.py` validates `return` against an allowlist and raises `InvalidReturnObject`
on a typo. It also normalizes `updateTemplate` and `ownerOrg`. The
`complexFields` flag skips all of that. It is read as a raw magic string deep
inside the schema generator.

Send `"complexFields": "Structured"` and the comparison fails. The response is a
200 with legacy all-string schemas and no indication that the flag was ignored.

## Finding 5: `$schema` contradicts the tuple keywords

`src/providers/terraform_opentofu/recommendation.py:122`

The schema declares `"$schema": "http://json-schema.org/schema#"`. That URI has
no version, so it resolves to the current draft, 2020-12. The tuple mapper emits
draft-07 keywords:

```json
"coordinates": {
  "type": "array",
  "items": [ { "type": "string" }, { "type": "number" } ],
  "additionalItems": false,
  "minItems": 2, "maxItems": 2
}
```

Under 2020-12 an array-valued `items` is invalid and `additionalItems` is not a
keyword. Tuple validation there uses `prefixItems`. The comment at
`schema_mapper.py:34` states the draft-07 intent, so pin the declaration to
`http://json-schema.org/draft-07/schema#`.

## Finding 6: `tuple([])` produces an empty items array

`src/providers/terraform_opentofu/schema_mapper.py:37`

```json
"empty_tuple": { "type": "array", "items": [], "additionalItems": false,
                 "minItems": 0, "maxItems": 0 }
```

rjsf decides a schema is a fixed array with
`Array.isArray(schema.items) && schema.items.length > 0`. That test is false
here, so the field goes to the normal array renderer with an array-valued
`items`. The other three tuple keywords assume the fixed array renderer.

`tuple([])` is legal Terraform.

---

## Findings not shown in this branch

These need no fixture. They are visible in the diff.

**Every type string is parsed twice.** `recommendation.py:82`. The structured
branch calls `schema_for_variable`, then `ui_schema_for_variable`. Each one calls
`parse_type` on the same string and rebuilds the same AST. The vpc fixture has
236 variables, so that is 472 parses instead of 236. The second call's
`except TypeParseError` is also dead in this path, because the first parse
already succeeded. Parse once and pass the node to `type_to_schema` and
`ui_schema_for_type`. Both are already public.

**Dead builder in structured mode.** `recommendation.py:50`. `SchemaBuilder()`,
`add_schema(...)` and `json_object` are allocated on every structured request and
never read. Move them into the legacy branch.

**Quadratic genson loop.** `recommendation.py:107`. `json_object` never resets,
and `add_object(json_object)` runs once per variable over the growing dict. For
236 variables that is about 28,000 property merges to build 236 string
properties. The defect predates this branch, but the diff re-indented the block
without addressing it.

**Comment style.** `type_parser.py:49` uses a semicolon and the compound modifier
`context-free`. The project style rules forbid both in code comments. Also
`recommendation.py:81` (`round-trips`), `schema_mapper.py:91` (`fixed-array`) and
`test_type_parser.py:105` (`trimmed-down`).

**Fixtures have no provenance.** The branch vendors 3,845 lines copied from the
terraform-aws-modules vpc, eks and ec2-instance modules, which are Apache-2.0.
No file records the upstream URL, the pinned tag or the license. A later reader
cannot tell whether an assertion drift is a parser regression or an upstream
change.

---

## Test status

97 new tests pass. One failure in `test_module_grouping.py` is unrelated and is
present on `main` too.
