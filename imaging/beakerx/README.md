# BeakerX in a Box

[![Bunson JVM notebooks](https://openj.ai/bunson3.png)](https://openj.ai/bunson.html)

Bring the JVM to JupyterLab with a ready-to-run BeakerX image. Groovy, Scala,
and Clojure kernels are built into one environment, alongside current
JupyterLab and Java 25.

Learn more about the JVM notebook experience in [Bunson on OpenJ](https://openj.ai/bunson.html).

## Start JupyterLab

Keep your notebooks on the host and mount them into the container:

```bash
mkdir -p notebooks
docker run --rm -it \
  -p 8888:8888 \
  -v "$PWD/notebooks:/workspace/notebooks" \
  ecapriolo/beakerx:latest
```

Open the tokenized URL printed by JupyterLab. The default image runs as the
unprivileged `beakerx` user. The notebook directory is `/workspace/notebooks`.

For environments that require root:

```bash
docker run --rm -it \
  -p 8888:8888 \
  -v "$PWD/notebooks:/workspace/notebooks" \
  ecapriolo/beakerx:latest-root
```

## Local Builds

Build both ARM64 and AMD64 variants with:

```bash
./build.sh
```

Publish architecture manifests with `./push.sh`. Set `JUPYTER_TOKEN` when
launching the container for a stable login token.
