# Working on basilisk

| Folder | Holds |
|---|---|
| `rack.toml.wstemplate` | The can's name, toolchain, description and needs. Each commit writes `rack.toml` from it, with the commit's version: change this file, not `rack.toml` |
| `rack.toml` | The can's manifest. `rack lock` writes `rack.lock`, `MODULE.bazel` and `BUILD.bazel` from it |
| `src/`, `specs/`, `proofs/`, `lemmas/` | The can's source, what its contracts say, their proofs, and lemmas for its users |
| `conformance/` | web-platform-tests' cases, pinned by hash, and the program that runs them |
| `examples/basic_auth/` | A program that uses basilisk |
| `tools/` | `bazel.sh`, which builds the last two from this repository, and `mutants.sh` |

You need rack, the project tool of RattleRack, and its toolchain 0.3.58. Before a change is done:

```sh
rack lock && rack test                           # every proof, and the tests
conformance/run.sh                               # the 80 cases
(cd examples/basic_auth && ../../tools/bazel.sh test //:basic_auth_test)
tools/mutants.sh /tmp/mutants                    # breaks the code, and checks that tests and proofs notice
```

The folders below the first three rows are not in the can: `rack can list` shows what is.

If you change what a function does, change the mutant in `tools/mutants.sh` that breaks it.
