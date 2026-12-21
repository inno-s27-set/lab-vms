{ pkgs }:
let
  inherit (pkgs) lib dockerTools;
  pull =
    imageName: finalImageTag: digest: hash:
    dockerTools.pullImage {
      inherit imageName finalImageTag hash;
      imageDigest = "sha256:" + digest;
      arch = "amd64";
    };
  # Pinned images for a generic course Python project: the database,
  # reverse proxy and observability services from the observability
  # fixture, pgAdmin for SQL inspection, plus the Python 3.13 slim
  # base its Dockerfile builds from.
  # Keep digests and tags in lockstep with
  # fixtures/lab-observability/compose.yaml and app/Dockerfile.
  images = {
    postgres =
      pull "postgres" "17.6" "00bc86618629af00d2937fdc5a5d63db3ff8450acf52f0636ec813c7f4902929"
        "sha256-JgAoZ6abV7Rh2MkJu976zMoJ/BJ8AoRl95VKF7aNE/8=";
    caddy =
      pull "caddy" "2.10.2" "c3d7ee5d2b11f9dc54f947f68a734c84e9c9666c92c88a7f30b9cba5da182adb"
        "sha256-VoeLEDVjGZ/fDllpUw138cIzaSsc9ByLt6aGsuhmKUA=";
    openobserve =
      pull "public.ecr.aws/zinclabs/openobserve" "v1.2.0"
        "896361d533cac56ef346d940b1ddd6664e04d5f9606bd80b4a2e28069a33020e"
        "sha256-ajgvzcsmDk/M9DL0tBxa+YLx+Kh7dobNwwJPUKksrpY=";
    python =
      pull "python" "3.13.9-slim-bookworm"
        "b685a4fa58bb19d1814d78a1ec0f0208f351452724f78b20212c984d6e124a34"
        "sha256-NLYgVbLoeJ//orSC4Hpe63PYiqrXD/Op/9yfqI8lL1g=";
    pgadmin =
      pull "dpage/pgadmin4" "9.10" "8c128407f45f1c582eda69e71da1a393237388469052e3cc1e6ae4a475e12b70"
        "sha256-WTZdTGWhYZgf91ntKxDu23Ss4Ca1SDJ+c0Ga2BrT7RE=";
  };
  layer =
    name: contents:
    dockerTools.buildLayeredImage {
      name = "lab-${name}";
      tag = "1";
      inherit contents;
      maxLayers = 12;
    };
  bases = {
    # Offline-ready application base: the course-standard Python web
    # dependencies from the pinned nixpkgs, so a project image can be
    # rebuilt with no network. Projects with their own uv.lock still
    # build their locked environment from the pulled Python base when
    # online; this base only guarantees the standard stack is present.
    app = layer "app" [
      (pkgs.python313.withPackages (p: [
        p.fastapi
        p.uvicorn
        p.psycopg
        p.httpx
      ]))
    ];
  };
in
pkgs.runCommand "lab-bundle"
  {
    nativeBuildInputs = [
      pkgs.python3
      pkgs.zstd
    ];
  }
  ''
    mkdir "$out"
    cd "$out"
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (key: archive: ''
        cp ${archive} ${key}.tar
      '') images
    )}
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (key: archive: ''
        gzip -dc ${archive} > ${key}.tar
      '') bases
    )}
    python ${./manifest.py} > manifest
    for archive in *.tar; do
      zstd -10 -q -f "$archive" -o "$archive.zst"
      rm "$archive"
    done
  ''
