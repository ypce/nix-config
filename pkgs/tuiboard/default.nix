# Upstream has no lockfile. To update, bump version and hash, then in the tag's source:
#   npm install --package-lock-only --ignore-scripts, and copy package-lock.json here.
{
  lib,
  buildNpmPackage,
  importNpmLock,
  fetchFromGitHub,
  bun,
  makeWrapper,
}:

buildNpmPackage (finalAttrs: {
  pname = "tuiboard";
  version = "0.16.0";

  src = fetchFromGitHub {
    owner = "NazzarenoGiannelli";
    repo = "tuiboard";
    tag = "v${finalAttrs.version}";
    hash = "sha256-tTXUbf345vmRIgDUMIjHTZTNe89zIynl9KXpb0ky8Hs=";
  };

  postPatch = "install -m 644 ${./package-lock.json} package-lock.json";
  npmDeps = importNpmLock {
    npmRoot = finalAttrs.src;
    packageLock = lib.importJSON ./package-lock.json;
  };
  inherit (importNpmLock) npmConfigHook;
  npmFlags = [ "--ignore-scripts" ];
  dontNpmBuild = true;
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall
    npm prune --omit=dev --ignore-scripts
    app=$out/lib/tuiboard
    mkdir -p $app
    cp -r bin src node_modules package.json tsconfig.json bunfig.toml $app/
    # The boot splash is painted on the main screen (before OpenTUI's alt screen) and is
    # left above the prompt after quitting.
    makeWrapper ${lib.getExe bun} $out/bin/tuiboard --add-flags "$app/bin/tuiboard.ts" \
      --set TUIBOARD_NO_SPLASH 1
    runHook postInstall
  '';

  meta = {
    description = "Terminal kanban on plain Markdown, with a planner, agenda and agent view";
    homepage = "https://github.com/NazzarenoGiannelli/tuiboard";
    license = lib.licenses.mit;
    mainProgram = "tuiboard";
    platforms = lib.platforms.darwin;
  };
})
