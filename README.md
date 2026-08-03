# sg-nocode-e2e

E2E test target for the StackGuardian no-code schema generation
(variables-to-jsonschema-lambda, structured complexFields mode).

Each branch carries its own `variables.tf` with one category of test cases.
The template `demo-org/sg-nocode-e2e` has one revision per branch.

| Branch             | Covers                                                        |
|--------------------|---------------------------------------------------------------|
| `primitives`       | string, bool, number, float default, untyped                  |
| `collections`      | list(string), set(number), map(string), list(number)          |
| `objects`          | object types, optional() with defaults, nested quotes         |
| `nested-complex`   | map(object), list(object), tuple, set(object)                 |
| `fallbacks`        | any, legacy quoted types, bare keywords, unparseable defaults |
| `mixed`            | realistic slice mixing all of the above, sensitive var        |
| `failing-review`   | valid Terraform that the generator maps to broken schemas     |
| `sensitive-review` | sensitive on containers, and validation block stripping       |

`failing-review` and `sensitive-review` are not categories. They hold the
reproduction cases for two rounds of code review on
`feat/add-complex-field-support`. See `review.md` on each branch.
