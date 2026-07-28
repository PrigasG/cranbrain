# List the rules known to cranbrain

Returns the rule registry used by
[`cran_check()`](https://prigasg.github.io/cranbrain/reference/cran_check.md).
The `mode` column distinguishes automated checks, heuristic review
flags, and checklist-only guidance. The `authority` column records where
each rule comes from: `"cookbook"` for the CRAN Cookbook,
`"cran-policy"` for the CRAN Repository Policy, and `"wre"` for Writing
R Extensions. Rule IDs are stable and carry a matching prefix (`CB-`,
`POL-`, `WRE-`). `last_verified` records the date on which the packaged
interpretation was last compared with its authority.

## Usage

``` r
cran_rules()
```

## Value

A data frame with one row per rule and columns describing its ID,
category, severity, checking mode, authority, source, verification date,
and recommended action.

## Examples

``` r
rules <- cran_rules()
subset(rules, authority != "cookbook")
#>              id category
#> 25  POL-NET-001  network
#> 26 POL-CODE-001     code
#> 27 WRE-CODE-001     code
#> 28 WRE-CODE-002     code
#> 30  POL-NET-002  network
#> 31  POL-NET-003  network
#> 32 WRE-CODE-003     code
#>                                                          title severity
#> 25     Fail gracefully when internet resources are unavailable   review
#> 26     Restore environment variables changed with Sys.setenv()   review
#> 27        Use packageStartupMessage() in .onLoad and .onAttach  warning
#> 28 Do not call library() or require() inside package functions  warning
#> 30          Download software and data over secure connections  warning
#> 31                     Prefer https:// for documentation links   review
#> 32             Avoid hard-coded absolute paths in package code   review
#>         mode   authority
#> 25 heuristic cran-policy
#> 26 heuristic cran-policy
#> 27 automated         wre
#> 28 automated         wre
#> 30 automated cran-policy
#> 31 heuristic cran-policy
#> 32 heuristic         wre
#>                                                                          source
#> 25        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 26        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 27                https://cran.r-project.org/doc/manuals/R-exts.html#Load-hooks
#> 28        https://cran.r-project.org/doc/manuals/R-exts.html#Suggested-packages
#> 30        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 31        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 32 https://cran.r-project.org/doc/manuals/R-exts.html#Writing-portable-packages
#>    last_verified
#> 25    2026-07-27
#> 26    2026-07-27
#> 27    2026-07-27
#> 28    2026-07-27
#> 30    2026-07-27
#> 31    2026-07-27
#> 32    2026-07-27
#>                                                                                                                                                                        fix
#> 25 Wrap internet access so functions, examples, tests, and vignettes degrade with an informative message (not an error or check failure) when the resource is unavailable.
#> 26                                                       Restore the previous value with on.exit() or withr::local_envvar(); do not leave the user's environment modified.
#> 27                                   Replace cat(), print(), writeLines(), or message() in startup hooks with packageStartupMessage() so startup output can be suppressed.
#> 28                  Declare hard dependencies in Imports and use requireNamespace() for optional ones; library()/require() inside functions alters the user's search path.
#> 30                                        Use https:// (or another secure mechanism) for downloads; CRAN policy requires secure download mechanisms for software and data.
#> 31 Switch http:// links in DESCRIPTION, Rd files, README, and vignettes to https:// where the site supports it; plain-http links draw reviewer attention and may redirect.
#> 32                        Replace absolute or user-specific paths with system.file(), tempdir(), tools::R_user_dir(), or a user-supplied argument so the code is portable.
```
