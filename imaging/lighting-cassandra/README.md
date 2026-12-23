# Preinitialized Cassandra

This image is intended for fast, single-node Cassandra integration tests. It
starts from the upstream Cassandra image, initializes Cassandra once during
the image build, and stores the resulting system state and a small dummy table
in the image.

Build both architectures:

```bash
./build.sh
```

Publish architecture tags and the multi-architecture manifest:

```bash
./push.sh
```

The image contains the `arizona_dummy.dummy_kv` table. It must not be used as a
multi-node cluster image because the baked host identity and ring state are
intentionally shared by every container.
