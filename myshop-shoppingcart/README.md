# myshop-shoppingcart

An example client project demonstrating how to consume the schema from `../myshop-schema` and generate code locally — **without buf.build**.

This is what each real consumer service would look like in its own repo.

## Setup

Install the buf CLI:

```bash
brew install bufbuild/buf/buf
```

Install protoc plugins for Ruby:

```bash
gem install grpc-tools          # provides protoc-gen-ruby
gem install twirp               # provides protoc-gen-twirp_ruby
```

Install Ruby dependencies:

```bash
bundle install
```

## Generate code from the schema

```bash
buf generate
```

This reads `buf.gen.yaml`, pulls proto files from `../myshop-schema`, and generates:

```
lib/proto/
  user_pb.rb        ← generated (gitignored)
  user_twirp.rb     ← generated (gitignored)
```

Generated files are **gitignored** — they are build artifacts, not source code. Regenerate them any time by running `buf generate` again.

## Run the example

```bash
bundle exec ruby example.rb
```

## How this differs from the anti-pattern

| Anti-pattern | This pattern |
|-------------|--------------|
| Schema repo generates `.rb` files and publishes a gem | Schema repo only has `.proto` files |
| This client installs the gem | This client runs `buf generate` itself |
| Upgrading schema = bump gem version | Upgrading schema = change `directory` path or switch to `buf.build/yourorg/my-schema:v1.x.x` |

## Switching to buf.build later

When the schema is published to buf.build, update `buf.gen.yaml`:

```yaml
# before (local)
inputs:
  - directory: ../myshop-schema

# after (buf.build — pin to a version)
inputs:
  - module: buf.build/yourorg/proto-schema-example:v1.0.0
```

No other changes needed.
