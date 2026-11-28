# up-spark

Apache Spark 4.2.1 with Scala 2.13 and Java 25, built from the official
Apache Spark Docker source for Kubernetes use.

The Dockerfile is based on:

```text
apache/spark-docker/4.2.1/scala2.13-java25-ubuntu
```

## Build Locally

```bash
./up-spark/build.sh
```

The build wrapper follows the existing `opencode` image convention. It builds
separate `arm64` and `amd64` tags using the configured Docker contexts.

Default contexts are:

```text
arm64 -> colima
amd64 -> colima-x86
```

On Linux, the wrapper automatically uses the standard Docker context instead
of Colima. Cross-architecture builds require QEMU/binfmt support in BuildKit.
For Docker Engine, install it once with:

```bash
docker run --privileged --rm tonistiigi/binfmt --install all
```

Set `USE_COLIMA=true` to force the macOS/Colima behavior.

## Push To Docker Hub

Authenticate first:

```bash
docker login
./up-spark/push.sh
```

## Interactive Shell

Enter the container:

```bash
./up-spark/enter_container.sh
```

The interactive helpers automatically select the local architecture tag. To
override it explicitly:

```bash
ARCH_SUFFIX=amd64 ./up-spark/enter_container.sh
```

Start Spark's Scala shell directly:

```bash
./up-spark/spark-shell.sh
```

Pass Spark shell arguments normally:

```bash
./up-spark/spark-shell.sh --master local[4]
```

The push wrapper publishes both architecture tags and creates the combined
multi-architecture manifest.

Then build and push:

```bash
./up-spark/build-push.sh
```

Default image:

```text
ecapriolo/up-spark:4.2.1-scala2.13-java25-ubuntu-r1
```

Override the image or platform when needed:

```bash
VERSION=test IMAGE_REPO=ecapriolo/up-spark \
  ./up-spark/build.sh

VERSION=test IMAGE_REPO=ecapriolo/up-spark \
  ./up-spark/push.sh
```

The image remains Apache Spark licensed. The Apache Spark source Dockerfile
and entrypoint are Apache License 2.0 material.
