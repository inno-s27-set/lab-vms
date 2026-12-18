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
  images = {
    postgres =
      pull "postgres" "17.6" "00bc86618629af00d2937fdc5a5d63db3ff8450acf52f0636ec813c7f4902929"
        "sha256-JgAoZ6abV7Rh2MkJu976zMoJ/BJ8AoRl95VKF7aNE/8=";
    caddy =
      pull "caddy" "2.10.2" "c3d7ee5d2b11f9dc54f947f68a734c84e9c9666c92c88a7f30b9cba5da182adb"
        "sha256-VoeLEDVjGZ/fDllpUw138cIzaSsc9ByLt6aGsuhmKUA=";
    observe =
      pull "public.ecr.aws/zinclabs/openobserve" "v1.2.0"
        "896361d533cac56ef346d940b1ddd6664e04d5f9606bd80b4a2e28069a33020e"
        "sha256-ajgvzcsmDk/M9DL0tBxa+YLx+Kh7dobNwwJPUKksrpY=";
    pgadmin =
      pull "dpage/pgadmin4" "9.10" "8c128407f45f1c582eda69e71da1a393237388469052e3cc1e6ae4a475e12b70"
        "sha256-WTZdTGWhYZgf91ntKxDu23Ss4Ca1SDJ+c0Ga2BrT7RE=";
  };
  layer =
    name: contents:
    dockerTools.buildLayeredImage {
      name = "gym-${name}";
      tag = "1";
      inherit contents;
      maxLayers = 12;
    };
  bases = {
    api = layer "api" [
      (pkgs.python313.withPackages (p: [
        p.fastapi
        p.uvicorn
      ]))
    ];
    frontend = layer "frontend" [ pkgs.esbuild ];
    verify = layer "verify" [ pkgs.python313 ];
  };
in
pkgs.runCommand "gym-bundle"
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
