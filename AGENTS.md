# AGENTS notes for Dream Test

This file is a reminder of things the AI agent (and future maintainers) tends to get wrong or forget, especially around Gleam and this codebase.

It is **not** user-facing documentation. It exists to reduce repeated mistakes.

## 1. Gleam Functions & Named Arguments

- Gleam **does** support labeled/named arguments, but **only** when the function is defined with labeled parameters.
- If a function is defined with positional parameters, you cannot add labels at the call site.
- For complex, multi-parameter APIs in this project, we prefer **config records** with named fields rather than long positional argument lists.
  - Example (preferred):
    ```gleam
    let config = ParallelConfig(max_concurrency: 4, default_timeout_ms: 5000)

    run_tree_parallel(config: config, tree: tree)
    ```

## 2. Imports & Namespaces

- In Gleam, importing specific names from a module using `{...}` **also** brings the module name into scope.
  - `import dream_test/unit.{describe, it}` imports `unit` and the unqualified values `describe` and `it`.
  - `import dream_test/matchers.{require_match}` imports `matchers` and the unqualified value `require_match`, so `matchers.match_equal` and `require_match(...)` are both valid.
- Only use `as` when you genuinely need to distinguish between two different modules with the **same** final name.
  - Do **not** write `import dream_test/matchers as should`; it adds no information and is banned in this project.
- To avoid duplicate imports and confusion, follow the project standards:
  - Use unqualified imports for:
    - `describe`, `it` from `dream_test/unit`.
    - Piped helpers like `require_match` from `dream_test/matchers`.
    - Core types via `{type ...}` imports when the module name adds no clarity.

## 3. Type Imports

- To import a **type** unqualified, use the `type` syntax:
  - `import dream_test/types.{type TestResult, full_name}`
  - Then use `TestResult` and `full_name` directly.
- Importing a constructor or value without `type` does **not** make it available as a type.
  - If you see "There is a value in scope with the name X, but no type in scope with that name", you probably forgot `type`.

## 4. Reserved Words & Module Names

- `assert` is a **reserved word** in Gleam.
  - Do **not** use it as a directory or module name (e.g. `dream_test/assert`).
  - Use `matchers` instead (e.g. `dream_test/matchers`).

## 5. Pattern Matching & Blocks

- In `case` expressions, each branch must return an expression. If multiple expressions are needed, wrap them in `{ ... }`.
  - Example:
    ```gleam
    case node {
      Test(name: name, ..) -> [full_name(groups: name_prefix, name: name)]

      Group(name: name, tests: tests, ..) -> {
        let new_prefix = list.append(name_prefix, [name])
        collect_test_names(new_prefix, tests, [])
      }

      _ -> []
    }
    ```
- Forgetting `{ .. }` around multiple expressions in a branch leads to syntax errors like "I was expecting an expression after this".

## 6. List Helpers

- `gleam/list` does **not** have `concat` the way some other languages do.
  - Use `list.append(left, right)` to append one list to another.
  - For prefixing, something like `list.append(name_prefix, [name])` is appropriate.

## 7. Avoid Currying & Fluent APIs

- Do **not** return functions from assertion helpers for general chaining.
  - This project prefers simple, multi-argument functions that are pipe-friendly.
- Correct pattern for assertions:
  - `value |> should |> match_equal(expected) |> require_match("message")`
  - Not: `value |> should.be_equal(expected)` (old pattern without chaining).

## 8. No Closures, No Anonymous Functions

- Project standard: no closures capturing outer scope in library code.
- No anonymous `fn` in library modules; every function should be named and top-level.
- When tempted to use an inline anonymous function, instead define a small named helper.
- Only two closures are allowed in library code: the function that starts a process (`spawn_unlinked(fn() { ... })`), and a stored callback that must capture data (for example the Gherkin scenario body in a `Node`). The body of each is exactly one call to a named top-level function. See STANDARDS.md, "The two allowed closures".
- Never write a closure only to adapt a user function to a stored type. Store the function in the shape the user wrote (`types.NoInput(setup)` or `types.WithInput(setup)`) and call it with `types.call`.
- To run a function later (for example in a sandbox), pass the function and its input as two parameters, as `sandbox.run_isolated(config, run, input)` does.
- Erlang FFI: use a list comprehension or `fun name/arity`, not `fun(X) -> ... end`.

## 9. Check STANDARDS.md Before Designing APIs

- Before introducing new modules, types, or APIs, re-read `STANDARDS.md` to:
  - Avoid nested `case` expressions.
  - Use config records for multi-parameter functions.
  - Keep imports and naming consistent (no `ctx`, `res`, etc.).
  - Use unqualified imports where they improve readability.

## 10. When Unsure About Gleam Semantics

- Do **not** guess about core language or standard library behavior.
- Instead:
  - Consult the Gleam tour or official docs.
  - Or write a tiny bootstrap/experiment module to compile and run.
- Examples of things worth double-checking:
  - Exact names and signatures of `gleam/list` functions.
  - Import syntax for `{type ...}` and mixed type/value imports.
  - How labeled arguments interact with function definitions.

This file should grow over time as more recurring pitfalls are discovered. The goal is to fail less noisily and keep the code and knowledge around it aligned.

<!-- dream_quality:agents:start dream_test -->

Follow these rules in each change to the package `dream_test`. `gleam run -m our_standards` checks the first list.

- `Exceptions.NoReason`: A nolint comment gives its reason after --.
- `Exceptions.UnknownRule`: A nolint comment names a rule of the run.
- `Exceptions.Repeated`: A nolint comment does not repeat another for the same rule and line.
- `Exceptions.Unused`: A nolint comment covers a problem of its rule.
- `Lint.BannedCalls`: The code calls no function on the list. `calls` is `persistent_term:put; erlang:put; application:set_env`. Only in `src/**`.
- `Types.NoPairedOptions`: No two Option fields of a private or opaque type are both set or both empty at each place that builds it.
- `Lint.NoNestedCase`: Cases are nested at most `max_depth` levels deep. `max_depth` is `1`.
- `Lint.NoAnonymousLogic`: The body of an anonymous function is one call. Only in `src/**`.
- `Lint.NoKeptCapture`: A capture goes straight to a function. Only in `src/**`.
- `Functions.FewPaths`: A function has at most `max_paths` paths, unless its whole body is one case with no branch in its subject, and each branch is one expression with no case and no block. `max_paths` is `2`.
- `Api.NoFunctionResult`: A public function returns a value, not a function.
- `Lint.NoHiddenUnusedParameter`: A private function that the module only calls has no _ parameter.
- `Lint.NoPanic`: The code has no panic. Only in `src/**`.
- `Lint.NoLetAssert`: The code has no let assert. Only in `src/**`.
- `Lint.NoAssert`: The code has no assert. Only in `src/**`.
- `Lint.NoTodo`: The code has no todo. Only in `src/**`.
- `Lint.NoEcho`: The code has no echo. Only in `src/**`.
- `Naming.NoGetFromStorage`: A get_ function reads no storage. `storage` is `simplifile`.
- `Functions.BoolPrefix`: A function whose name starts with a listed prefix returns a written Bool. `prefixes` is `is_; has_`.
- `Naming.ListedVerb`: Each function starts with a listed verb, or is named as its value. `named_types` is `Rule`.
  - `verbs`:
    - `create_*`
    - `build_*`
    - `get_*`
    - `walk_*`
    - `find_*`
    - `count_*`
    - `compare_*`
    - `set_*`
    - `add_*`
    - `remove_*`
    - `omit_*`
    - `trim_*`
    - `sort_*`
    - `apply_*`
    - `split_*`
    - `join_*`
    - `parse_*`
    - `format_*`
    - `serialize_*`
    - `deserialize_*`
    - `is_*`
    - `has_*`
    - `validate_*`
    - `require_*`
    - `match_*`
    - `route_*`
    - `handle_*`
    - `recover_from_*`
    - `authenticate_*`
    - `authorize_*`
    - `start_*`
    - `run_*`
    - `stop_*`
    - `shutdown_*`
    - `init_*`
    - `load_*`
    - `save_*`
    - `print_*`
    - `store_*`
    - `restore_*`
    - `delete_*`
    - `copy_*`
    - `*_to_*`
- `Naming.NoModulePrefix`: A public function name does not start with the module name.
- `Naming.NoPropertyWithoutGet`: A function that reads a field starts with get_.
- `Naming.BannedWords`: No name has a banned word. `words` is `ctx; req; res; cfg; msg; val; db; conn; args; err; idx; acc`.
- `Naming.BannedFirstWords`: No function name starts with a banned word. `words` is `do; manage`.
- `Imports.NoNeedlessQualification`: A name is qualified only when it clashes.
- `Modules.NoModuleAndFolder`: No name is both a public module and a public folder.
- `Modules.InternalFolders`: A hidden module is in the folder of its job.
- `Modules.HiddenOutsideInternal`: Only the modules under <package>/internal/ are hidden.
- `Api.NoInternalAttribute`: @internal is only for an item that must stay in the module of an opaque type. `allow` is `opaque`. `callers` is `own`.
- `Modules.PartOrder`: The parts of a file are in the order of `order`. `order` is `imports; types; public_functions; private_functions`.
- `Lint.NoErrorDiscard`: A case directly on a call names the reason of each Error.
- `Lint.NoDroppedError`: No function of gleam/result or gleam/option drops an error of a known type that a call to a public function of the package gives.
- `Api.NoTextError`: A public Result has an error type, not String.
- `Api.NoNilError`: A public Result has an error type, not Nil.
- `Api.SharedError`: Each error type of a package reaches the shared error type. `shared_type` is `dream_errors.Error`.
  - `packages`:
    - `dream_errors`
    - `dream_quality`
    - `dream_test`
    - `dream_snippets`
    - `dream_http_client`
    - `dream_socket_server`
    - `dream_ets`
    - `dream_json`
    - `dream_uuid`
    - `dream_config`
    - `dream_http_server`
    - `dream_opensearch`
    - `dream_postgres`
    - `dream_standards`
    - `dream_quality_matchers`
    - `dream`
    - `dream_mock_server`
    - `dream_model`
    - `dream_migrate`
- `Lint.NoInspectedError`: No error of a known type that a call to a public function of the package gives becomes text through string.inspect.
- `Api.NoHiddenType`: A public signature names only types that a user can import.
- `Functions.ClientPlace`: A client is the first parameter, or the last one without a label. `types` is `Connection; Client; Server`. `place` is `last`.
- `Functions.NoFixedOption`: No Option parameter gets the same kind of value from each call.
- `Functions.NoFixedText`: No parameter that only picks a branch of a case gets a fixed text from each call.
- `Imports.ForbiddenImports`: The files import no forbidden module. `modules` is `*/internal; */internal/**`. Only in `test/**`.
- `Tests.NoHiddenCode`: A test uses only the public API. Only in `test/**`.
- `Tests.NoLostAssertion`: No test throws the result of an assertion away. `assertions` is `dream_test/matchers.or_fail_with`.
- `Tests.NoComparedBool`: No matcher of Bool gets a comparison. `matchers` is `dream_test/matchers.be_true; dream_test/matchers.be_false`. `steps` is `dream_test/matchers.should`.
- `Tests.OneMatcherPerFile`: A file has one matcher. `type_name` is `dream_test/types.MatchResult`. Only in `test/**`.
- `Tests.TestFileForModule`: Each public module with a public function has a test file.
- `Tests.ArrangeActAssert`: Each test has a comment line for each of its sections, in order. `functions` is `dream_test/unit.it; dream_test/unit.skip; dream_test/unit_context.it; dream_test/unit_context.skip`. `sections` is `Arrange; Act; Assert`. `optional_sections` is `Arrange`.
- `Docs.ModuleDoc`: Each module in src has a //// comment.
- `Docs.FunctionDoc`: Each public function in src has a doc comment.
- `Docs.TypeDoc`: Each public type in src has a doc comment.
- `Docs.ConstructorDoc`: Each constructor of a public type in src has a doc comment.
- `Docs.ConstantDoc`: Each public constant in src has a doc comment.
- `Docs.FunctionExample`: The doc comment of each public function in src has a Gleam example.
- `Docs.ReadmeMissingSection`: The README has each section of the list. `sections` is `What is *?; Features; A Quick Example; Installation; Guides; Requirements; About Dream; Contributing; License`.
- `Docs.ReadmeExtraSection`: The README has no section that is not on the list. `sections` is `What is *?; Features; A Quick Example; Installation; Guides; Requirements; About Dream; Contributing; License`.
- `Docs.ReadmeSectionOrder`: The sections of the README are in the order of the list. `sections` is `What is *?; Features; A Quick Example; Installation; Guides; Requirements; About Dream; Contributing; License`.
- `Docs.FenceLanguage`: Each code fence names its language.
- `Docs.GuideContents`: Each guide links to its own headings.
- `Erlang.NoAnonymousFun`: Erlang code passes named functions, not anonymous ones.
- `Git.CommitTitle`: The title of a commit is type(scope): text. `types` is `feat; fix; docs; refactor; test; perf; build; ci; chore`. `type_case` is `exact`. `scope` is `needed`. `scopes` is empty. `scope_patterns` is empty. `breaking_mark` is `allowed`. `first_letter` is `any`.
  - The title names the main subject of the commit. The scope is the issue number, such as DRM-123, or the part of the project when there is no issue. Add ! before the colon for a breaking change.
- `Git.CommitSections`: The text of a commit has each heading of the list. `headings` is `## Why This Change Was Made; ## What Was Changed; ## Note to Future Engineer`. `free_types` is empty. `free_type_case` is `exact`.
  - Run git config commit.cleanup scissors, so that Git keeps the ## headings.
  - `## Why This Change Was Made`: The reason for the change. The diff already shows what changed.
  - `## What Was Changed`: Each change, one per line.
  - `## Note to Future Engineer`: The fact that the next engineer needs. Humor goes here, after the fact, and never about a person, a project or a tool.
- `Git.CommitSectionOrder`: The headings of a commit come in the order of the template. `headings` is `## Why This Change Was Made; ## What Was Changed; ## Note to Future Engineer`. `free_types` is empty. `free_type_case` is `exact`.
- `Git.EmptyCommitSection`: Each section of a commit holds text. `headings` is `## Why This Change Was Made; ## What Was Changed; ## Note to Future Engineer`. `free_types` is empty. `free_type_case` is `exact`.
- `Git.TextBeforeSections`: The body of a commit starts with a heading of the template. `headings` is `## Why This Change Was Made; ## What Was Changed; ## Note to Future Engineer`. `free_types` is empty. `free_type_case` is `exact`.
- `Git.BlankLineAfterTitle`: An empty line stands between the title and the body.
- `Git.BranchPrefix`: A branch name starts with a prefix of the list. `prefixes` is `feature/; fix/; release/`. `base` is `main`.
- `Git.PullRequestLabel`: A pull request has a label.
- `Files.NecessaryFiles`: The package has each file of the list.
  - `paths`:
    - `README.md`
    - `LICENSE`
    - `CHANGELOG.md`
    - `CONTRIBUTING.md`
    - `CODE_OF_CONDUCT.md`
    - `SECURITY.md`
    - `docs/guides/`
    - `releases/release-*.md`
    - `Makefile`
    - `.github/workflows/`
    - `.gitignore`
- `Git.ForbiddenFiles`: No secret file is in Git. `patterns` is `**/.env; **/.env.*; **/*.pem; **/*.key; **/*.p12`. `allowed` is `**/.env.example; test/**/*.pem; test/**/*.key; test/**/*.p12`. `path_case` is `any`.
- `Git.ForbiddenFilesIgnored`: Git ignores secret files. `patterns` is `**/.env; **/.env.*; **/*.pem; **/*.key; **/*.p12`. `allowed` is `**/.env.example; test/**/*.pem; test/**/*.key; test/**/*.p12`. `path_case` is `any`.
- `Docs.ReleaseNoteMissingSection`: Each release note has each section of the list. `sections` is `Key Highlights; What's New; Testing; Upgrading; Documentation; Community`.
- `Imports.NoGitDependency`: A package on Hex has no dependency with a Git address.
- `Imports.NoPathDependency`: A package on Hex has no dependency with a path.
- `Imports.DependencyLevels`: Each package under `[dependencies]` is at a lower level than the package.
  - `levels`, in order:
    1. `dream_errors`
    2. `dream_quality, dream_test, dream_snippets, dream_http_client, dream_socket_server, dream_ets, dream_json, dream_uuid, dream_config`
    3. `dream_http_server, dream_opensearch, dream_postgres, dream_standards, dream_quality_matchers`
    4. `dream, dream_mock_server, dream_model, dream_migrate`
- `Imports.ForbiddenDevelopmentDependencies`: No development dependency of a package is one that `forbidden` forbids for it.
  - `forbidden`:
    - `dream_errors: dream_test, dream_quality, dream_standards, dream_snippets`
    - `dream_test: dream_quality, dream_standards, dream_snippets`
    - `dream_snippets: dream_quality, dream_standards`
    - `dream_quality: dream_standards`
    - `dream_quality_matchers: dream_standards`

No tool checks these rules. Do each check before you commit.
- `Functions.LookForExisting`: A new function does a job that no function of the package does yet.
  1. For each function that the change adds, say in one sentence what it does.
  2. Search the package for a function that already does that job, also under another name.
  3. Where two functions have the same body, ask whether they state one fact or two, such as two defaults that are both 10.
  - Good: Each new function does a job that no other function does, and two bodies that are the same state two different facts.
  - If not: Call the function that exists, and delete the new one.
- `Functions.ClosureException`: A closure in src is one of the three exceptions of 3.2.
  1. Find each anonymous function in src that the change adds and whose body uses a name from outside it, such as fn() { send_count(result, limit) }.
  2. Name the exception of 3.2 that it is: the start of a process, a callback that a framework stores, or a library outside Dream that takes only one shape of function, with a comment that says why.
  - Good: Each closure in src is one of the three exceptions, and its body is one call to a named function.
  - If not: Give the value to a named function as a parameter, and pass that function.
- `Git.ReasonInWhy`: The section Why This Change Was Made gives the reason, not the diff again.
  1. Read the section ## Why This Change Was Made of each commit.
  2. For each line, ask whether it says why the change was needed, or only says again what the diff shows.
  - Good: Each line gives a reason that the diff does not show.
  - If not: Write the problem that the change solves, or the need that it meets.
- `Git.TitleNamesSubject`: The title of a commit names its main subject.
  1. Read the title of each commit next to the titles of the commits before it.
  2. Ask whether the title alone tells this commit from each other one.
  3. Read the diff, and ask whether the title is true of it.
  - Good: The title names the main subject, and the diff does what it says.
  - If not: Name the main subject of the change in the title.
- `Git.HumorInNote`: Humor is only in the note, and never about a person, a project or a tool.
  1. Read each section of the message of each commit, and find each joke.
  2. Check that each joke is in ## Note to Future Engineer, after the useful fact.
  3. Check that no joke is about a person, a project or a tool.
  - Good: Each joke is in the note, after the fact, and laughs with the reader.
  - If not: Move the joke into the note, after the fact. Take out a joke about a person, a project or a tool.
- `Errors.NoDroppedReason`: No Error(_) in src drops a reason.
  1. Search the changed files of src for Error(_) and for a case clause that does not name the error.
  2. For each one, ask whether it throws a reason away, also where Lint.NoErrorDiscard does not look: a case on a value, not on a call.
  - Good: Each error keeps its reason, or the code says in its type why there is none.
  - If not: Keep the reason in the error, or map it to a constructor that holds it.
- `Errors.TextAtBoundary`: Errors stay typed, and become text only at a boundary.
  1. Find each place in the change where an error becomes text.
  2. For each one, ask whether it is a system boundary: a log, a response to a client, or a message to a person.
  3. For each public error type, check that it has one constructor for each thing that can go wrong.
  - Good: Each error is a type until a boundary, and only the boundary makes text of it.
  - If not: Return the typed error, and make the text at the boundary.
- `Naming.FullWords`: Names are full words.
  1. Read each name that the change adds: functions, types, constructors, fields, parameters and variables.
  2. For each short form, check that it is one that everyone knows, such as id, http, url or json.
  - Good: Each name is made of full words.
  - If not: Write the word out.
- `Naming.CorrectVerb`: Each function starts with the correct verb.
  1. For each function that the change adds, say in one sentence what it does.
  2. Find its first word in the table of 4.1, and compare the job of that verb with your sentence.
  3. For each function whose name starts with no verb of the table, check the four conditions of "A function named as the value that it gives" in 4.1.
  4. For each function that gives a type on the list `named_types` of `Naming.ListedVerb`, read the name that the value holds, write it in snake case, and compare it with the name of the function: `no_nested_case` makes the rule `NoNestedCase`. If they differ, rename the function to the snake case of the value's name, or give it a verb.
  5. For each function with no verb that has one word, no parameter, or a return type that is an alias or comes from another package, check the four conditions and the two exceptions of 4.1: a builder step, and a factory where only one thing can be meant. If none holds, give the function the verb of its job.
  - Good: The job of each first word is what the function does, and each function with no verb meets the four conditions.
  - If not: Rename the function to the verb whose job it does, everywhere in one change.
- `Naming.PluralNoun`: The noun of a function is plural when it gives more than one item.
  1. For each function that the change adds, read its return type, and say if it gives more than one item.
  2. For each one that gives more than one item, read the last word of its name, and say if that word has a plural.
  - Good: Each function that gives more than one item ends with a plural noun, where the word has a plural: `find_imports` and `load_orders` give a list, `find_import` and `load_order` give one.
  - If not: Rename the function to the plural noun, everywhere in one change.
- `Naming.ValueNameOnlyMakes`: A function named as the value that it gives only makes the value.
  1. List each function that the change adds whose name starts with no verb of the table of 4.1.
  2. Read the body of each one, and list each thing that it does besides make the value: a read of storage, a process that it starts, a change to a state.
  - Good: Each function named as its value only makes the value. Its parameters set the value up. It reads nothing from storage, starts nothing and changes nothing.
  - If not: Give the function the verb of the table of 4.1 whose job it does, everywhere in one change.
- `Naming.PrefixProposal`: Each new prefix has a pull request to Dream.
  1. List each first word of a function that the table of 4.1 does not have.
  2. For each one, find the pull request to Dream that adds it to the naming page.
  - Good: Each new prefix has a pull request to Dream.
  - If not: Open a pull request to Dream that adds the prefix, with its purpose, when to use it, examples and when not to use it.
- `Code.NoWarnings`: Zero warnings.
  1. Run gleam build --warnings-as-errors.
  - Good: The build has no warning.
  - If not: Write the missing code, or remove what is not used. Do not hide a value with _.
- `Code.Formatted`: The code is formatted.
  1. Run gleam format --check src test.
  - Good: The check finds nothing to change.
  - If not: Run gleam format.
- `Api.ArgumentOrder`: The subject is first, then what does the work, then labels.
  1. For each public function that the change adds, find its subject, the value that it acts on.
  2. Check that the subject is first, and the labels last. `Functions.ClientPlace` checks the place of a connection, a client or a server.
  3. Check that a person who acts is by:.
  - Good: Each new function has the same order as the other functions of the package.
  - If not: Put the parameters in the order of 8.1 and 8.2.
- `Api.OptionalFactsInPipe`: Optional facts are pipe steps.
  1. For each public function that the change adds, list its parameters.
  2. For each one, ask whether a caller always needs it.
  - Good: Each optional fact, or fact that can repeat, is a pipe step, and only needed facts are arguments.
  - If not: Make the optional fact a pipe step that sets it.
- `Api.EachFactOnce`: No two arguments of one call can disagree.
  1. For each public function that the change adds, take two of its arguments at a time.
  2. Ask whether one of them already holds the other, such as a person who already has an organization.
  - Good: No call can name a fact two times.
  - If not: Take the argument away, and read the fact from the value that holds it.
- `Api.MistakeDoesNotCompile`: The compiler stops each mistake that it can.
  1. List what a user can get wrong with each public function that the change adds.
  2. For each mistake, ask whether the compiler stops it.
  - Good: The compiler stops each mistake that a type can stop.
  - If not: Make the required fact an argument, or give the unfinished value its own type.
- `Api.PublicHasUse`: Each public name has a user who needs it, and none is public for a test.
  1. For each name that the change makes public, name the user who needs it.
  2. Check that no test is its only caller.
  - Good: Each public name has a user outside the tests.
  - If not: Make the name private, and test it through the public API.
- `Tests.WrittenOut`: Each case is its own it, with one assertion on the value that Act named.
  1. Read each test that the change adds.
  2. Check that Act runs the code one time, that Assert makes one assertion on the value that Act named, and that it compares exact values. Tests.ArrangeActAssert checks the comment lines of the parts.
  - Good: Each it tests one case, with one assertion on the named value.
  - If not: Split the test into one it for each case, and name the value that Act gives.
- `Tests.NameStatesBehavior`: Each test name states the behavior, and stays true if the code or the test is rewritten.
  1. Read the name of each test that the change adds.
  2. Ask whether the name stays true if the code is written another way, or the test checks the same behavior another way.
  - Good: Each name states what the code does for a user.
  - If not: Rename the test to the behavior that it shows.
- `Tests.AssertionIsMatcher`: Each assertion is a matcher.
  1. Read the Assert part of each test that the change adds.
  2. Check that no test computes a Bool or a count and then compares it.
  - Good: Each assertion is a matcher of Dream Test or of test/matchers/.
  - If not: Use the matcher that says what failed, or write one in test/matchers/.
- `Tests.AttackTheCode`: The tests attack the code.
  1. For each function that the change adds or changes, list the inputs that can break it: nothing, the edges, the wrong thing, too much, the wrong order, a broken world and a hostile user.
  2. Find a test for each one that applies.
  - Good: Each kind of input that can break the code has a test.
  - If not: Write the test for each missing kind.
- `Tests.FailsOnOldCode`: For a bug fix, the test fails on the old code.
  1. Run the new test on the code before the fix.
  2. Check that it fails there, and passes with the fix.
  - Good: The test fails on the old code and passes on the new code.
  - If not: Change the test until it fails on the old code.
- `Tests.FullCoverage`: Coverage is 100%.
  1. Run gleam test, and read the coverage line of each file of src.
  - Good: Each file of src has 100% coverage.
  - If not: Test the missing lines through the public API, or delete code that no public call reaches.
- `Docs.TestedBlock`: Each code block has a tested file and a badge.
  1. For each code block that the change adds to a doc, find its file under test/snippets/.
  2. Check the heading with the badge above it, and run gleam run -m dream_snippets.
  - Good: Each block has its file, its badge, and Dream Snippets finds no problem.
  - If not: Put the code in a file under test/snippets/, run it from a test, and add the heading with the badge.
- `Docs.ChangelogEntry`: The changelog has an entry.
  1. Read the entry of the next version in CHANGELOG.md.
  2. Check that it names each change that a user sees.
  - Good: The changelog names each change of this pull request that a user sees.
  - If not: Add the entry under the next version.
- `Docs.SpeakWellOfOthers`: Nothing speaks badly of another project.
  1. Read each text that the change adds: docs, comments, commit messages and the pull request.
  2. Find each place that names another project, tool or person, and read it again.
  - Good: Each such place states the fact and the reason.
  - If not: State the fact and the reason, with no judgment and no joke about them.
- `Git.CorrectLabels`: Each pull request has the correct labels.
  1. Read the labels of the pull request.
  2. Compare them with what the change does.
  - Good: Each label is true of the change.
  - If not: Set the labels that say what the change does.

The pull request has a box for each check of the second list. Tick each box after you do its check.

<!-- dream_quality:agents:end dream_test -->
