{ python3Packages }:

python3Packages.buildPythonApplication {
  pname = "feedGen";
  version = "0.1.0";
  pyproject = true;
  src = ./.;

  build-system = [ python3Packages.setuptools ];
  dependencies = [ python3Packages.pyexiv2 ];

  meta.mainProgram = "feedGen";
}
