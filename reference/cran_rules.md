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
#>                 id        category
#> 25     POL-NET-001         network
#> 26    POL-CODE-001            code
#> 27     POL-GEN-001         general
#> 28    POL-COMM-001      submission
#> 29      POL-IP-001       licensing
#> 30    POL-DESC-001     description
#> 31    POL-DESC-002     description
#> 32    POL-CODE-002            code
#> 33     POL-LIC-001       licensing
#> 34    POL-PORT-001     portability
#> 35    POL-NAME-001      submission
#> 36     POL-DEP-001    dependencies
#> 37     POL-DEP-002    dependencies
#> 38    POL-CODE-003            code
#> 39    POL-CODE-004            code
#> 40    POL-CODE-005            code
#> 41    POL-PRIV-001         privacy
#> 42 POL-CONTENT-001         content
#> 43    POL-CODE-006            code
#> 44    POL-CODE-007   compiled-code
#> 45     POL-SEC-001        security
#> 46     POL-NET-004         network
#> 47     POL-NET-005         network
#> 48  POL-CHANGE-001     maintenance
#> 49     POL-BIN-001 binary-packages
#> 50     POL-SUB-001      submission
#> 51     POL-SUB-002      submission
#> 52     POL-SUB-003      submission
#> 53     POL-SUB-004      submission
#> 54     POL-SUB-005      submission
#> 55     POL-SUB-006      submission
#> 56     POL-SUB-007      submission
#> 57   POL-RESUB-001    resubmission
#> 58   POL-RESUB-002    resubmission
#> 59   POL-RESUB-003    resubmission
#> 60   POL-RESUB-004    resubmission
#> 61    WRE-CODE-001            code
#> 62    WRE-CODE-002            code
#> 64     POL-NET-002         network
#> 65     POL-NET-003         network
#> 66    WRE-CODE-003            code
#>                                                                                          title
#> 25                                     Fail gracefully when internet resources are unavailable
#> 26                                     Restore environment variables changed with Sys.setenv()
#> 27                                   CRAN packages must be non-trivial and publication quality
#> 28                    Correspond with CRAN through the designated channels in plain ASCII text
#> 29                               Copyright, authorship, licenses, and trademarks must be clear
#> 30                         DESCRIPTION must identify one human maintainer with a working email
#> 31                         DESCRIPTION citations should use author-year plus DOI, ISBN, or URL
#> 32                                     Source packages must not contain binary executable code
#> 33                               CRAN must be able to distribute every component in perpetuity
#> 34                                       Packages should run on at least two major R platforms
#> 35                           Package names must not conflict with current or archived packages
#> 36 Dependencies must come from standard repositories and optional packages must be conditional
#> 37                     Use released dependency versions and avoid strict orphaned dependencies
#> 38                                               Package code must not terminate the R process
#> 39                                 Do not tamper with loaded code or another package namespace
#> 40                                 Examples and tests must not leave external software running
#> 41                               Do not transmit session information without user confirmation
#> 42                                 Package content should remain professional and non-divisive
#> 43                                                             Use only documented public APIs
#> 44                                         Do not disable stack checks or compiler diagnostics
#> 45                                          Do not disable SSL or TLS certificate verification
#> 46                                    Minimize external requests and avoid rate-limit failures
#> 47                           Installation downloads must be fixed-version and adequately timed
#> 48                                   Coordinate changes that could disrupt other CRAN packages
#> 49                                   CRAN builds binary packages from accepted source packages
#> 50                                Submit a correctly named source tarball built with current R
#> 51                                       Run R CMD check --as-cran on the tarball with R-devel
#> 52                                  Explain unavoidable warnings, notes, and special treatment
#> 53                                           Check reverse dependencies before package updates
#> 54                                          Explain a changed maintainer or submitter identity
#> 55                                          Do not submit another tarball while one is pending
#> 56                              Use the CRAN submission form and accept its confirmation email
#> 57                            Address prior feedback and increase the version for resubmission
#> 58                                       Space routine updates and wait for CRAN check results
#> 59                                          Investigate macOS arm64 issues before resubmission
#> 60                                  Give downstream maintainers notice of breaking API changes
#> 61                                        Use packageStartupMessage() in .onLoad and .onAttach
#> 62                                 Do not call library() or require() inside package functions
#> 64                                          Download software and data over secure connections
#> 65                                                     Prefer https:// for documentation links
#> 66                                             Avoid hard-coded absolute paths in package code
#>    severity      mode   authority
#> 25   review heuristic cran-policy
#> 26   review heuristic cran-policy
#> 27   review checklist cran-policy
#> 28   review checklist cran-policy
#> 29   review checklist cran-policy
#> 30    error automated cran-policy
#> 31   review checklist cran-policy
#> 32    error automated cran-policy
#> 33   review checklist cran-policy
#> 34   review checklist cran-policy
#> 35   review checklist cran-policy
#> 36   review checklist cran-policy
#> 37   review checklist cran-policy
#> 38    error automated cran-policy
#> 39    error automated cran-policy
#> 40   review heuristic cran-policy
#> 41   review checklist cran-policy
#> 42   review checklist cran-policy
#> 43    error automated cran-policy
#> 44   review checklist cran-policy
#> 45    error automated cran-policy
#> 46   review checklist cran-policy
#> 47   review checklist cran-policy
#> 48   review checklist cran-policy
#> 49   review checklist cran-policy
#> 50   review checklist cran-policy
#> 51   review checklist cran-policy
#> 52   review checklist cran-policy
#> 53   review checklist cran-policy
#> 54   review checklist cran-policy
#> 55   review checklist cran-policy
#> 56   review checklist cran-policy
#> 57   review checklist cran-policy
#> 58   review checklist cran-policy
#> 59   review checklist cran-policy
#> 60   review checklist cran-policy
#> 61  warning automated         wre
#> 62  warning automated         wre
#> 64  warning automated cran-policy
#> 65   review heuristic cran-policy
#> 66   review heuristic         wre
#>                                                                          source
#> 25        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 26        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 27               https://cran.r-project.org/web/packages/policies.html#Preamble
#> 28               https://cran.r-project.org/web/packages/policies.html#Preamble
#> 29        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 30        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 31        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 32        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 33        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 34        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 35        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 36        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 37        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 38        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 39        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 40        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 41        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 42        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 43        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 44        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 45        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 46        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 47        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 48        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 49        https://cran.r-project.org/web/packages/policies.html#Binary-packages
#> 50             https://cran.r-project.org/web/packages/policies.html#Submission
#> 51             https://cran.r-project.org/web/packages/policies.html#Submission
#> 52             https://cran.r-project.org/web/packages/policies.html#Submission
#> 53             https://cran.r-project.org/web/packages/policies.html#Submission
#> 54             https://cran.r-project.org/web/packages/policies.html#Submission
#> 55             https://cran.r-project.org/web/packages/policies.html#Submission
#> 56             https://cran.r-project.org/web/packages/policies.html#Submission
#> 57      https://cran.r-project.org/web/packages/policies.html#Re_002dsubmission
#> 58      https://cran.r-project.org/web/packages/policies.html#Re_002dsubmission
#> 59      https://cran.r-project.org/web/packages/policies.html#Re_002dsubmission
#> 60      https://cran.r-project.org/web/packages/policies.html#Re_002dsubmission
#> 61                https://cran.r-project.org/doc/manuals/R-exts.html#Load-hooks
#> 62        https://cran.r-project.org/doc/manuals/R-exts.html#Suggested-packages
#> 64        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 65        https://cran.r-project.org/web/packages/policies.html#Source-packages
#> 66 https://cran.r-project.org/doc/manuals/R-exts.html#Writing-portable-packages
#>    last_verified
#> 25    2026-08-05
#> 26    2026-08-05
#> 27    2026-08-05
#> 28    2026-08-05
#> 29    2026-08-05
#> 30    2026-08-05
#> 31    2026-08-05
#> 32    2026-08-05
#> 33    2026-08-05
#> 34    2026-08-05
#> 35    2026-08-05
#> 36    2026-08-05
#> 37    2026-08-05
#> 38    2026-08-05
#> 39    2026-08-05
#> 40    2026-08-05
#> 41    2026-08-05
#> 42    2026-08-05
#> 43    2026-08-05
#> 44    2026-08-05
#> 45    2026-08-05
#> 46    2026-08-05
#> 47    2026-08-05
#> 48    2026-08-05
#> 49    2026-08-05
#> 50    2026-08-05
#> 51    2026-08-05
#> 52    2026-08-05
#> 53    2026-08-05
#> 54    2026-08-05
#> 55    2026-08-05
#> 56    2026-08-05
#> 57    2026-08-05
#> 58    2026-08-05
#> 59    2026-08-05
#> 60    2026-08-05
#> 61    2026-08-05
#> 62    2026-08-05
#> 64    2026-08-05
#> 65    2026-08-05
#> 66    2026-08-05
#>                                                                                                                                                                              fix
#> 25       Wrap internet access so functions, examples, tests, and vignettes degrade with an informative message (not an error or check failure) when the resource is unavailable.
#> 26                                                             Restore the previous value with on.exit() or withr::local_envvar(); do not leave the user's environment modified.
#> 27                                                            Confirm the package has a clear, useful purpose and is ready for distribution; CRAN is not a development platform.
#> 28                                   Use the submission form or the designated CRAN addresses, write plain-text ASCII correspondence, and do not contact individual maintainers.
#> 29                        Audit every bundled component, preserve upstream notices, record contributors/copyright holders in Authors@R or COPYRIGHTS, and confirm trademark use.
#> 30                                                                                     Declare exactly one creator ('cre') in Authors@R with a monitored personal email address.
#> 31                                                             Review citations in Description: use author-year style followed by a DOI/ISBN, or a URL for unpublished material.
#> 32                                                         Remove compiled executables and objects from the source tarball; build them from included source during installation.
#> 33                                     Use an accepted open-source license, include convertible source for every component, and disclose license changes in submission comments.
#> 34                                                                           Test portable behavior on multiple CRAN platforms and explain any unavoidable platform restriction.
#> 35                                                           Search current and archived CRAN plus Bioconductor for case-insensitive name conflicts before the first submission.
#> 36                          Verify strong dependencies are on CRAN/Bioconductor, declare other optional repositories, and guard Suggests/Enhances usage with requireNamespace().
#> 37                                                                   Check against current CRAN/Bioconductor releases; do not require development versions or orphaned packages.
#> 38                                                             Remove q()/quit() and compiled-code abort/exit/STOP calls; signal an R condition or return an error code instead.
#> 39                                                      Remove assignInNamespace(), unlockBinding(), or similar namespace mutation unless explicit maintainer agreement applies.
#> 40                                                       Avoid launching browsers, viewers, or other programs during checks; if unavoidable, explicitly close the exact process.
#> 41                                                  Document all telemetry or diagnostics uploads and obtain explicit user confirmation before transmitting session information.
#> 42                                                                         Review bundled code, data, examples, and displayed text for avoidable offensive or divisive material.
#> 43                                                                      Remove .Internal() and access to undocumented objects through :::; use documented exported APIs instead.
#> 44                                                     Review compiled-code flags and build scripts; retain stack checking, warnings, diagnostics, and symbols required by CRAN.
#> 45                                                       Keep peer and host verification enabled; install or select a valid trust store instead of bypassing certificate checks.
#> 46                                                        Cache responsibly, minimize requests, respect service limits, and make HTTP 403/429 responses non-fatal during checks.
#> 47 Avoid installation downloads where possible; otherwise pin the exact source version, use a secure mechanism, and set a sufficient timeout for downloads larger than a few MB.
#> 48                                                     Assess downstream impact and agree significant ecosystem disruption with CRAN maintainers before publicity or submission.
#> 49                                                       Submit only the source tarball; verify dependencies and external software are available across target binary platforms.
#> 50                                                                     Upload only an R CMD build tarball named PACKAGE_VERSION.tar.gz using the current R release or R-patched.
#> 51                                                      Check the exact upload tarball with current R-devel where possible, plus relevant Windows/macOS services and URL checks.
#> 52                                  Eliminate warnings and significant notes or explain each unavoidable result and any special build/vignette treatment in the submission form.
#> 53                                         Run reverse-dependency checks, especially for your own packages and strong reverse dependencies, and analyze changes in check status.
#> 54                          Explain submissions by a non-maintainer and maintainer email changes; provide confirmation from the designated or previous maintainer when possible.
#> 55                                                                               Wait for CRAN's response to the current upload before making another submission of the package.
#> 56                                                                          Submit through CRAN's web form, accept the confirmation email, and do not email the package tarball.
#> 57                                                        Use the submission form comment to explain every correction and preferably increase the version for each resubmission.
#> 58                                                    Avoid unnecessary frequent updates and wait until the published check page is fully updated before submitting corrections.
#> 59                                                                                                        Use macbuilder when the CRAN results show macOS arm64 or M1mac issues.
#> 60                             Contact affected reverse-dependency maintainers at least two weeks before submitting a breaking API change and disclose the coordination to CRAN.
#> 61                                         Replace cat(), print(), writeLines(), or message() in startup hooks with packageStartupMessage() so startup output can be suppressed.
#> 62                        Declare hard dependencies in Imports and use requireNamespace() for optional ones; library()/require() inside functions alters the user's search path.
#> 64                                              Use https:// (or another secure mechanism) for downloads; CRAN policy requires secure download mechanisms for software and data.
#> 65       Switch http:// links in DESCRIPTION, Rd files, README, and vignettes to https:// where the site supports it; plain-http links draw reviewer attention and may redirect.
#> 66                              Replace absolute or user-specific paths with system.file(), tempdir(), tools::R_user_dir(), or a user-supplied argument so the code is portable.
```
