# proto-schema-example

An example repo demonstrating the **right way to share Protocol Buffer schemas** across multiple services and languages.

---

## Getting Started

Try the full example locally — no buf.build account needed.

**1. Install the buf CLI**

```bash
brew install bufbuild/buf/buf
```

**2. Install protoc plugins for Ruby**

```bash
gem install grpc-tools    # provides protoc-gen-ruby
gem install twirp         # provides protoc-gen-twirp_ruby
```

**3. Install client dependencies**

```bash
cd myshop-shoppingcart
bundle install
```

**4. Generate code from the schema**

```bash
buf generate
```

This reads `../myshop-schema/user.proto` and generates Ruby stubs into `lib/proto/`.

**5. Run the example**

```bash
bundle exec ruby example.rb
```

---

## Problem Observed

A common workflow seen in many teams:

```
 schema-repo/
 └── protos/user.proto
         │
         │  1. developer merges proto change to main
         ▼
    CI pipeline
         │  2. auto-generates Ruby, Python, Go files
         │  3. commits generated files back to main
         ▼
 schema-repo/
 ├── protos/user.proto
 ├── lib/generated/user_pb.rb       ← auto-committed by CI
 ├── lib/generated/user_pb2.py      ← auto-committed by CI
 └── dispatches gem / pip package to registry
         │
         ▼
  consumer repos install the package
```

This is an anti-pattern because:

- The schema repo auto-commits machine-generated code into main — git history becomes noisy and meaningless
- The schema repo takes ownership of every language's generator config and versioning — a concern that doesn't belong there
- Consumers are locked to whatever generator version CI used at publish time
- A CI change to the Ruby generator can silently break the Python package built in the same pipeline
- Adding a new language means changing the schema repo's CI, not the consumer's
- Consumers can't adopt a schema change until the pipeline has finished regenerating and dispatching all packages

---

## The right pattern (what this repo demonstrates)

```
 proto-schema-example (this repo)
 └── myshop-schema/user.proto       ← only .proto files, nothing generated

         │  versioned release (e.g. v1.2.0)
         ▼

   buf.build/yourorg/my-schema      ← hosted schema registry

         │                │                │
         ▼                ▼                ▼
   Rails service     Python service    Go service
   runs buf generate  runs buf generate  runs buf generate
   gets Ruby stubs    gets Python stubs  gets Go stubs
```

**Each consumer generates code in their own repo, in their own language, on their own schedule.** The schema repo has one job: define and version the contract.

---

## For schema authors (this repo)

### Publish a new version

```bash
git tag v1.2.0
git push origin v1.2.0
```

GitHub Actions automatically pushes the schema to buf.build. Done.

### One-time setup

1. Create a free account at [buf.build](https://buf.build)
2. Create a module named `my-schema` under your org
3. Update `buf.yaml` — replace `yourorg` with your buf.build org name
4. Add `BUF_TOKEN` to GitHub repo secrets → Settings → Secrets → Actions
   *(Generate the token at buf.build → Settings → Tokens)*

---

## For consumers (your service repo)

Add one file to your project and pin to the schema version you want:

```yaml
# buf.gen.yaml
version: v2
inputs:
  - module: buf.build/yourorg/my-schema:v1.2.0   # explicit version pin
plugins:
  - remote: buf.build/protocolbuffers/ruby        # swap for your language
  - remote: buf.build/grpc/ruby
```

Then run:

```bash
buf generate
```

Generated code is produced locally in your repo. When you are ready to upgrade the schema, bump the version in `buf.gen.yaml` and re-run.

### Supported languages (remote plugins)

| Language | Plugin |
|----------|--------|
| Ruby | `buf.build/protocolbuffers/ruby` |
| Python | `buf.build/protocolbuffers/python` |
| Go | `buf.build/protocolbuffers/go` |
| TypeScript | `buf.build/bufbuild/es` |
| Java | `buf.build/protocolbuffers/java` |

---

## Version pinning

| Use case | How to pin |
|----------|------------|
| Production / stable | `my-schema:v1.2.0` (semver tag) |
| Specific commit | `my-schema:<bsr-commit-hash>` |
| Always latest | `my-schema` (no pin — not recommended for prod) |

Git tags on this repo map 1:1 to BSR tags — `v1.2.0` here is exactly `v1.2.0` on buf.build.

---

## Schema safety

CI automatically checks for breaking changes before any schema change is merged:

```bash
buf breaking --against 'buf.build/yourorg/my-schema:v1.2.0'
```

Wire-incompatible changes (removed fields, renamed packages, changed field types) are **blocked automatically**.

---

## Example client

The [`myshop-shoppingcart/`](./myshop-shoppingcart) directory is an example Ruby consumer project. It references `../myshop-schema` directly via a local path — no buf.build account needed. This shows exactly what each real consumer service would look like in its own repo.

See [`myshop-shoppingcart/README.md`](./myshop-shoppingcart/README.md) for setup and usage.

---

## What lives in this repo

```
myshop-schema/                       ← proto schema definitions
  user.proto
  buf.yaml                           ← buf module config
myshop-shoppingcart/                 ← example consumer project
  buf.gen.yaml                       ← generates code from ../myshop-schema
  lib/proto/                         ← generated files land here (gitignored)
  example.rb                         ← usage example
.github/workflows/buf-push.yml      ← auto-publish myshop-schema/ to buf.build on git tag
```

**What does NOT live here:** generated `.rb`, `.py`, `.go` files — those belong in each consumer repo.

---

## Alternatives to buf.build

| Option | How it works | Trade-offs |
|--------|-------------|------------|
| **buf.build** ✓ | Push with `buf push`, consumers pull by tag/commit | Best DX, remote codegen, breaking change detection. Requires external account |
| **Git submodule** | Consumer repos include this repo as a submodule | No external dependency, but consumers must run `protoc` locally and pin via git commit |
| **GitHub Releases** | Attach a zipped `protos/` as a release asset, consumers download and run `protoc` | Zero external dependencies, low-tech. Manual download step in each consumer |
| **GitHub Packages** | Publish protos as a generic package artifact via `gh` CLI | Stays inside GitHub ecosystem. No remote codegen |
| **Self-hosted BSR** | Buf's enterprise on-prem registry | Full control, data residency. Requires running and maintaining infrastructure |
