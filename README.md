# sg-nocode-e2e

E2E test target for the StackGuardian no-code schema generation
(variables-to-jsonschema-lambda, structured complexFields mode).

Each branch carries its own `variables.tf` with one category of test cases.
The template `demo-org/sg-nocode-e2e` has one revision per branch.

| Branch           | Covers                                                        |
|------------------|---------------------------------------------------------------|
| `primitives`     | string, bool, number, float default, untyped                  |
| `collections`    | list(string), set(number), map(string), list(number)          |
| `objects`        | object types, optional() with defaults, nested quotes         |
| `nested-complex` | map(object), list(object), tuple, set(object)                 |
| `fallbacks`      | any, legacy quoted types, bare keywords, unparseable defaults |
| `mixed`          | realistic slice mixing all of the above, sensitive var        |
| `failing-review` | valid Terraform that the generator maps to broken schemas     |

The `failing-review` branch is not a category. It holds the reproduction cases
for the code review of `feat/add-complex-field-support`. See `review.md` on that
branch.
