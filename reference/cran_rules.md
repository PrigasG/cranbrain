# List the rules known to cranbrain

Returns the rule registry used by
[`cran_check()`](https://prigasg.github.io/cranbrain/reference/cran_check.md).
The `mode` column distinguishes automated checks, heuristic review
flags, and checklist-only guidance. The `authority` column records where
each rule comes from: `"cookbook"` for the CRAN Cookbook,
`"cran-policy"` for the CRAN Repository Policy, and `"wre"` for Writing
R Extensions. Rule IDs are stable and carry a matching prefix (`CB-`,
`POL-`, `WRE-`).

## Usage

``` r
cran_rules()
```

## Value

A data frame with one row per rule and columns describing its ID,
category, severity, checking mode, authority, source, and recommended
action.

## Examples

``` r
rules <- cran_rules()
subset(rules, authority != "cookbook")
#>              id category
#> 24  POL-NET-001  network
#> 25 POL-CODE-001     code
#> 26 WRE-CODE-001     code
#> 27 WRE-CODE-002     code
#>                                                          title severity
#> 24     Fail gracefully when internet resources are unavailable   review
#> 25     Restore environment variables changed with Sys.setenv()   review
#> 26        Use packageStartupMessage() in .onLoad and .onAttach  warning
#> 27 Do not call library() or require() inside package functions  warning
#>         mode   authority
#> 24 heuristic cran-policy
#> 25 heuristic cran-policy
#> 26 automated         wre
#> 27 automated         wre
#>                                                                   source
#> 24                 https://cran.r-project.org/web/packages/policies.html
#> 25                 https://cran.r-project.org/web/packages/policies.html
#> 26         https://cran.r-project.org/doc/manuals/R-exts.html#Load-hooks
#> 27 https://cran.r-project.org/doc/manuals/R-exts.html#Suggested-packages
#>                                                                                                                                                                        fix
#> 24 Wrap internet access so functions, examples, tests, and vignettes degrade with an informative message (not an error or check failure) when the resource is unavailable.
#> 25                                                       Restore the previous value with on.exit() or withr::local_envvar(); do not leave the user's environment modified.
#> 26                                   Replace cat(), print(), writeLines(), or message() in startup hooks with packageStartupMessage() so startup output can be suppressed.
#> 27                  Declare hard dependencies in Imports and use requireNamespace() for optional ones; library()/require() inside functions alters the user's search path.
```
