"""Compila um arquivo .tex para PDF usando um compilador LaTeX instalado."""

from __future__ import annotations

import argparse
import glob
import os
import shutil
import subprocess
import sys
from pathlib import Path


EXTENSOES_AUX = (
    ".aux",
    ".log",
    ".out",
    ".toc",
    ".lof",
    ".lot",
    ".fls",
    ".fdb_latexmk",
    ".synctex.gz",
    ".bbl",
    ".blg",
)


def localizar_executavel(nome: str) -> Path | None:
    """Procura um compilador LaTeX no PATH e em diretórios comuns do Windows."""
    no_path = shutil.which(nome)
    if no_path:
        return Path(no_path)

    home = Path.home()
    padroes = [
        str(home / "scoop" / "shims" / f"{nome}.exe"),
        str(home / "scoop" / "apps" / nome / "current" / f"{nome}.exe"),
        str(home / "AppData" / "Local" / "Microsoft" / "WinGet" / "Links" / f"{nome}.exe"),
        str(home / "AppData" / "Local" / "Programs" / "MiKTeX" / "miktex" / "bin" / "x64" / f"{nome}.exe"),
        rf"C:\Program Files\MiKTeX\miktex\bin\x64\{nome}.exe",
        rf"C:\texlive\*\bin\windows\{nome}.exe",
    ]
    for padrao in padroes:
        for encontrado in sorted(glob.glob(padrao), reverse=True):
            caminho = Path(encontrado)
            if caminho.is_file():
                return caminho
    return None


def selecionar_engine(preferida: str) -> tuple[str, Path]:
    """Seleciona e valida o compilador LaTeX a ser usado."""
    ordem = ["tectonic", "latexmk", "pdflatex", "xelatex", "lualatex"]
    if preferida != "auto":
        exe = localizar_executavel(preferida)
        if exe is None:
            raise FileNotFoundError(
                f"Compilador '{preferida}' não encontrado no PATH ou diretórios padrão."
            )
        return preferida, exe

    for nome in ordem:
        exe = localizar_executavel(nome)
        if exe is not None:
            return nome, exe

    raise FileNotFoundError(
        "Nenhum compilador LaTeX encontrado (tectonic, latexmk, pdflatex, xelatex, lualatex).\n"
        "Instale o Tectonic com 'scoop install tectonic' ou 'winget install tectonic-typesetting.tectonic'."
    )


def limpar_auxiliares(diretorio: Path, stem: str) -> None:
    """Remove arquivos auxiliares gerados durante a compilação LaTeX."""
    for ext in EXTENSOES_AUX:
        arq = diretorio / f"{stem}{ext}"
        if arq.is_file():
            arq.unlink()


def compilar_tex(
    tex_path: Path,
    engine: str = "auto",
    output_dir: Path | None = None,
    runs: int = 2,
    clean: bool = False,
) -> Path:
    """Compila um arquivo .tex para PDF e retorna o caminho do PDF gerado."""
    tex_abs = tex_path.resolve()
    if not tex_abs.is_file():
        raise FileNotFoundError(f"Arquivo .tex não encontrado: {tex_abs}")
    if tex_abs.suffix.lower() != ".tex":
        raise ValueError(f"O arquivo informado não possui extensão .tex: {tex_abs}")

    workdir = tex_abs.parent
    out_dir = output_dir.resolve() if output_dir else workdir
    out_dir.mkdir(parents=True, exist_ok=True)

    nome_engine, exe_engine = selecionar_engine(engine)
    print(f"[LaTeX] Compilando '{tex_abs.name}' com {nome_engine} ({exe_engine})...")

    env = os.environ.copy()
    env["PATH"] = f"{exe_engine.parent}{os.pathsep}{env.get('PATH', '')}"

    if nome_engine == "tectonic":
        cmd = [
            str(exe_engine),
            "-X",
            "compile",
            tex_abs.name,
            "--outdir",
            str(out_dir),
        ]
        total_passos = 1
    elif nome_engine == "latexmk":
        cmd = [
            str(exe_engine),
            "-pdf",
            "-interaction=nonstopmode",
            "-halt-on-error",
            f"-output-directory={out_dir}",
            tex_abs.name,
        ]
        total_passos = 1
    else:
        cmd = [
            str(exe_engine),
            "-interaction=nonstopmode",
            "-halt-on-error",
            f"-output-directory={out_dir}",
            tex_abs.name,
        ]
        total_passos = max(1, runs)

    for passo in range(1, total_passos + 1):
        if total_passos > 1:
            print(f"[LaTeX] Executando passagem {passo}/{total_passos}...")
        proc = subprocess.run(
            cmd,
            cwd=str(workdir),
            env=env,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        if proc.returncode != 0:
            if proc.stdout:
                print(proc.stdout)
            if proc.stderr:
                print(proc.stderr, file=sys.stderr)
            raise RuntimeError(
                f"Falha na compilação LaTeX (código {proc.returncode})."
            )

    pdf_path = out_dir / f"{tex_abs.stem}.pdf"
    if not pdf_path.is_file() or pdf_path.stat().st_size == 0:
        raise RuntimeError(f"Compilação terminou sem gerar o PDF esperado: {pdf_path}")

    if clean:
        limpar_auxiliares(out_dir, tex_abs.stem)

    print(f"[OK] PDF gerado com sucesso: {pdf_path} ({pdf_path.stat().st_size} bytes)")
    return pdf_path


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Compila um arquivo .tex para PDF usando Tectonic, latexmk ou TeX tradicional."
    )
    parser.add_argument(
        "tex_file",
        nargs="?",
        default="relatorio.tex",
        help="Caminho para o arquivo .tex (padrão: relatorio.tex).",
    )
    parser.add_argument(
        "--engine",
        choices=["auto", "tectonic", "latexmk", "pdflatex", "xelatex", "lualatex"],
        default="auto",
        help="Compilador LaTeX a utilizar (padrão: auto).",
    )
    parser.add_argument(
        "-o",
        "--output-dir",
        type=Path,
        default=None,
        help="Diretório de saída do PDF (padrão: mesmo diretório do .tex).",
    )
    parser.add_argument(
        "--runs",
        type=int,
        default=2,
        help="Número de passagens para pdflatex/xelatex/lualatex (padrão: 2).",
    )
    parser.add_argument(
        "--clean",
        action="store_true",
        help="Remove arquivos auxiliares após a compilação.",
    )

    args = parser.parse_args(argv)
    try:
        compilar_tex(
            tex_path=Path(args.tex_file),
            engine=args.engine,
            output_dir=args.output_dir,
            runs=args.runs,
            clean=args.clean,
        )
    except Exception as exc:
        print(f"[ERRO] {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
