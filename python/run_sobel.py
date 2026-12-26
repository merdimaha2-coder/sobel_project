"""Harnais de test pour sobel_lib.py (image, export/compare VHDL, webcam)."""

from __future__ import annotations

import argparse
import csv
import json
import sys
import time
from collections import deque
from pathlib import Path

import cv2
import numpy as np

from sobel_lib import compare_images, compare_norms, sobel

BLUR_KSIZE = (5, 5)
DEFAULT_VEC_DIR = "data/vectors"
DEFAULT_RES_DIR = "data/results"
WIN_NAME = "Sobel - golden model NumPy (q: quitter, b: flou)"

def prefilter(gray: np.ndarray, enabled: bool) -> np.ndarray:
    return cv2.GaussianBlur(gray, BLUR_KSIZE, 0) if enabled else gray


def opencv_reference(gray: np.ndarray, threshold: int):
    gx16 = cv2.Sobel(gray, cv2.CV_16S, 1, 0, ksize=3)
    gy16 = cv2.Sobel(gray, cv2.CV_16S, 0, 1, ksize=3)
    mag = cv2.add(cv2.convertScaleAbs(gx16), cv2.convertScaleAbs(gy16))
    edges = cv2.threshold(mag, threshold, 255, cv2.THRESH_BINARY)[1]
    inner = (slice(1, -1), slice(1, -1))
    return (gx16.astype(np.int32)[inner], gy16.astype(np.int32)[inner],
            mag[inner], edges[inner])


def run_image(args: argparse.Namespace) -> int:
    gray = cv2.imread(args.path, cv2.IMREAD_GRAYSCALE)
    if gray is None:
        print(f"Erreur : image introuvable ou illisible : {args.path}", file=sys.stderr)
        return 1
    if args.size:
        gray = cv2.resize(gray, tuple(args.size), interpolation=cv2.INTER_AREA)
    gray = prefilter(gray, args.blur)

    try:
        res = sobel(gray, args.threshold)
    except (ValueError, TypeError) as e:
        print(f"Erreur : {e}", file=sys.stderr)
        return 1

    h, w = gray.shape
    print(f"Entrée : {h} x {w}  ->  sortie : {res.edges.shape[0]} x {res.edges.shape[1]}"
          f"  (T = {args.threshold}, flou {'on' if args.blur else 'off'})")

    
    gx_cv, gy_cv, mag_cv, edges_cv = opencv_reference(gray, args.threshold)
    rows = [("Gx", res.gx, gx_cv), ("Gy", res.gy, gy_cv),
            ("Magnitude L1", res.mag, mag_cv), ("Binaire", res.edges, edges_cv)]
    print(f"\n{'NumPy vs OpenCV':<18}{'nb_diff':>9}{'max |d|':>9}{'MSE':>10}")
    for name, a, b in rows:
        r = compare_images(a, b)
        print(f"{name:<18}{r['nb_diff']:>9}{r['max_abs']:>9}{r['mse']:>10.3f}")


    n = compare_norms(res.gx, res.gy, args.threshold)
    print(f"\nL1 vs L2 : écart max {n['max_abs']:.1f}, écart moyen {n['mean_abs']:.2f}, "
          f"{n['nb_edge_diff']} pixels binaires différents")

    import matplotlib
    if args.no_show:
        matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    panels = [
        (gray, f"Entrée {h}x{w}"),
        (np.clip(np.abs(res.gx), 0, 255), "|Gx|"),
        (np.clip(np.abs(res.gy), 0, 255), "|Gy|"),
        (res.mag, "Magnitude L1"),
        (res.edges, f"Binaire (T={args.threshold})"),
    ]
    fig, axs = plt.subplots(1, 5, figsize=(16, 3.8))
    for ax, (img, title) in zip(axs, panels):
        ax.imshow(img, cmap="gray", vmin=0, vmax=255)
        ax.set_title(f"{title}\n{img.shape[0]}x{img.shape[1]}", fontsize=9)
        ax.axis("off")
    fig.tight_layout()
    if args.save:
        fig.savefig(args.save, dpi=150)
        print(f"\nFigure enregistrée : {args.save}")
    if not args.no_show:
        plt.show()
    plt.close(fig)
    return 0

def write_txt(img: np.ndarray, path: Path) -> None:
    np.savetxt(path, img.flatten(), fmt="%d")


def read_txt(path: Path, width: int, height: int) -> np.ndarray:
    data = np.atleast_1d(np.loadtxt(path, dtype=np.int64))
    if data.size != width * height:
        raise ValueError(f"{path} : {data.size} valeurs lues, {width * height} "
                         f"attendues ({width} x {height})")
    return data.reshape(height, width)


def run_export(args: argparse.Namespace) -> int:
    gray = cv2.imread(args.path, cv2.IMREAD_GRAYSCALE)
    if gray is None:
        print(f"Erreur : image introuvable ou illisible : {args.path}", file=sys.stderr)
        return 1
    gray = cv2.resize(gray, tuple(args.size), interpolation=cv2.INTER_AREA)
    gray = prefilter(gray, args.blur)
    try:
        res = sobel(gray, args.threshold)
    except (ValueError, TypeError) as e:
        print(f"Erreur : {e}", file=sys.stderr)
        return 1

    h, w = gray.shape
    vec, out = Path(args.vectors_dir), Path(args.results_dir)
    vec.mkdir(parents=True, exist_ok=True)
    out.mkdir(parents=True, exist_ok=True)

    write_txt(gray, vec / "input.txt")
    write_txt(res.mag, vec / "golden_mag.txt")
    write_txt(res.edges, vec / "golden_bin.txt")
    meta = {"width": w, "height": h, "threshold": args.threshold,
            "blur": args.blur, "source": Path(args.path).name}
    (vec / "meta.json").write_text(json.dumps(meta, indent=2))
    cv2.imwrite(str(out / "input_gray.png"), gray)

    print(f"Export : {Path(args.path).name} -> {w} x {h}, T = {args.threshold}")
    print(f"  {vec / 'input.txt'}       : {gray.size} lignes")
    print(f"  {vec / 'golden_mag.txt'}  : {res.mag.size} lignes ({w - 2} x {h - 2})")
    print(f"  {vec / 'golden_bin.txt'}  : {res.edges.size} lignes")
    print(f"\nSimulation à lancer avec :  W = {w}   H = {h}   T = {args.threshold}")
    stale = [f.name for f in vec.glob("vhdl_*.txt")]
    if stale:
        print(f"Attention : {', '.join(stale)} date d'une simulation précédente ; "
              f"relancer la simulation avant 'compare'.")
    return 0


def run_compare(args: argparse.Namespace) -> int:
    """Compare la sortie du VHDL au golden model. Code retour 1 si écart."""
    vec, out = Path(args.vectors_dir), Path(args.results_dir)
    meta = {}
    if (vec / "meta.json").exists():
        meta = json.loads((vec / "meta.json").read_text())
    w = args.width or meta.get("width")
    h = args.height or meta.get("height")
    t = args.threshold if args.threshold is not None else meta.get("threshold")
    if None in (w, h, t):
        print("Erreur : meta.json introuvable. Lancer 'export' d'abord, ou donner "
              "--width, --height et --threshold.", file=sys.stderr)
        return 1
    ow, oh = w - 2, h - 2

    try:
        gray = read_txt(vec / "input.txt", w, h).astype(np.uint8)
        g_mag = read_txt(vec / "golden_mag.txt", ow, oh)
        g_bin = read_txt(vec / "golden_bin.txt", ow, oh)
        v_mag = read_txt(vec / "vhdl_mag.txt", ow, oh)
        v_bin = read_txt(vec / "vhdl_bin.txt", ow, oh)
        ref = sobel(gray, t)
    except FileNotFoundError as e:
        print(f"Erreur : fichier introuvable ({e}). "
              f"Lancer 'export' puis la simulation avant 'compare'.", file=sys.stderr)
        return 1
    except (OSError, ValueError, TypeError) as e:
        print(f"Erreur : {e}", file=sys.stderr)
        print("(Si le nombre de valeurs est faux : vérifier W et H de la simulation, "
              "et que le flush de fin de trame est assez long.)", file=sys.stderr)
        return 1

    if not (np.array_equal(g_mag, ref.mag) and np.array_equal(g_bin, ref.edges)):
        print(f"Erreur : golden_*.txt ne correspondent pas à input.txt avec T = {t}. "
              f"Refaire 'export'.", file=sys.stderr)
        return 1

    _, _, cv_mag, cv_bin = opencv_reference(gray, t)
    l2 = sobel(gray, t, norm="l2")
    l2_mag = np.rint(l2.mag).astype(np.int64)

    tests = [
        ("VHDL vs golden", "mag", v_mag, g_mag),
        ("VHDL vs golden", "bin", v_bin, g_bin),
        ("VHDL vs OpenCV", "mag", v_mag, cv_mag),
        ("VHDL vs OpenCV", "bin", v_bin, cv_bin),
        ("VHDL vs NumPy L2", "mag", v_mag, l2_mag),
        ("VHDL vs NumPy L2", "bin", v_bin, l2.edges),
    ]
    out.mkdir(parents=True, exist_ok=True)
    print(f"Comparaison : {w} x {h} -> {ow} x {oh}, T = {t}\n")
    print(f"{'Comparaison':<20}{'type':<6}{'nb_diff':>9}{'max |d|':>9}{'MSE':>11}{'PSNR (dB)':>11}")
    rows = []
    for name, kind, a, b in tests:
        r = compare_images(a, b)
        rows.append([name, kind, r["nb_diff"], r["max_abs"], f"{r['mse']:.4f}", f"{r['psnr']:.2f}"])
        print(f"{name:<20}{kind:<6}{r['nb_diff']:>9}{r['max_abs']:>9}{r['mse']:>11.4f}{r['psnr']:>11.2f}")
    with open(out / "comparison.csv", "w", newline="") as f:
        wr = csv.writer(f)
        wr.writerow(["comparaison", "type", "nb_diff", "max_abs", "mse", "psnr"])
        wr.writerows(rows)

    cv2.imwrite(str(out / "vhdl_mag.png"), v_mag.astype(np.uint8))
    cv2.imwrite(str(out / "vhdl_bin.png"), v_bin.astype(np.uint8))

    d_mag, d_bin = v_mag != g_mag, v_bin != g_bin
    print(f"\nCSV : {out / 'comparison.csv'}")
    if d_mag.any() or d_bin.any():
        cv2.imwrite(str(out / "diff_mag.png"),
                    np.clip(np.abs(v_mag - g_mag) * 4, 0, 255).astype(np.uint8))
        cv2.imwrite(str(out / "diff_bin.png"), (d_bin * 255).astype(np.uint8))
        print(f"ECHEC : {int(d_mag.sum())} pixels de magnitude et {int(d_bin.sum())} "
              f"pixels binaires différents du golden model.")
        print("Premiers écarts (ligne, colonne : VHDL / golden) :")
        for r_, c_ in np.argwhere(d_mag | d_bin)[:5]:
            print(f"  ({r_}, {c_}) : mag {v_mag[r_, c_]} / {g_mag[r_, c_]}   "
                  f"bin {v_bin[r_, c_]} / {g_bin[r_, c_]}")
        print(f"Vérifier que T de la simulation vaut bien {t} (G_THRESHOLD).")
        return 1
    print("OK : VHDL identique au golden model (0 pixel de différence, MSE = 0, PSNR infini).")
    return 0


def run_webcam(args: argparse.Namespace) -> int:
    cap = cv2.VideoCapture(args.cam)
    if not cap.isOpened():
        print(f"Erreur : webcam {args.cam} indisponible.", file=sys.stderr)
        cap.release()
        return 1
    if args.size:
        cap.set(cv2.CAP_PROP_FRAME_WIDTH, args.size[0])
        cap.set(cv2.CAP_PROP_FRAME_HEIGHT, args.size[1])

    blur = args.blur
    calc_ms = deque(maxlen=args.window)   
    loop_ms = deque(maxlen=args.window)   
    all_calc, all_loop = [], []
    t_prev = None

    cv2.namedWindow(WIN_NAME)
    cv2.createTrackbar("Seuil T", WIN_NAME, args.threshold, 255, lambda _: None)

    try:
        while True:
            now = time.perf_counter()
            if t_prev is not None:
                dt = (now - t_prev) * 1000
                loop_ms.append(dt)
                all_loop.append(dt)
            t_prev = now

            ok, frame = cap.read()
            if not ok:
                print("Erreur : lecture de la webcam impossible.", file=sys.stderr)
                break

            thr = cv2.getTrackbarPos("Seuil T", WIN_NAME)
            gray = prefilter(cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY), blur)

            
            t0 = time.perf_counter()
            res = sobel(gray, thr)
            dt_calc = (time.perf_counter() - t0) * 1000
            calc_ms.append(dt_calc)
            all_calc.append(dt_calc)

            left = frame[1:-1, 1:-1]
            right = cv2.cvtColor(res.edges, cv2.COLOR_GRAY2BGR)
            out = cv2.hconcat([left, right])
            if loop_ms:
                loop_avg = sum(loop_ms) / len(loop_ms)
                fps = 1000.0 / loop_avg
            else:
                loop_avg, fps = 0.0, 0.0
            calc_avg = sum(calc_ms) / len(calc_ms)
            cv2.putText(out, f"calcul {calc_avg:.1f} ms | boucle {loop_avg:.1f} ms | {fps:.1f} FPS",
                        (10, 22), cv2.FONT_HERSHEY_SIMPLEX, 0.55, (0, 255, 0), 2)
            cv2.putText(out, f"T={thr} | flou {'on' if blur else 'off'}",
                        (10, 44), cv2.FONT_HERSHEY_SIMPLEX, 0.55, (0, 255, 0), 2)
            cv2.imshow(WIN_NAME, out)

            key = cv2.waitKey(1) & 0xFF
            if key in (ord("q"), 27):
                break
            if key == ord("b"):
                blur = not blur
            if cv2.getWindowProperty(WIN_NAME, cv2.WND_PROP_VISIBLE) < 1:
                break  # fenêtre fermée à la souris
    finally:
        cap.release()
        cv2.destroyAllWindows()

    if all_loop:
        m_loop = sum(all_loop) / len(all_loop)
        print(f"Moyenne : calcul {sum(all_calc) / len(all_calc):.2f} ms | "
              f"boucle {m_loop:.2f} ms | {1000 / m_loop:.1f} FPS")
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="Harnais de test du Sobel NumPy")
    sub = p.add_subparsers(dest="mode", required=True)

    pi = sub.add_parser("image", help="traite une image fixe")
    pi.add_argument("path", help="chemin de l'image")
    pi.add_argument("-t", "--threshold", type=int, default=100)
    pi.add_argument("--blur", action="store_true", help="flou gaussien avant Sobel")
    pi.add_argument("--size", type=int, nargs=2, metavar=("L", "H"),
                    help="redimensionne l'image (largeur hauteur)")
    pi.add_argument("--save", metavar="FICHIER", help="enregistre la figure")
    pi.add_argument("--no-show", action="store_true", help="n'ouvre pas la fenêtre Matplotlib")
    pi.set_defaults(func=run_image)

    pe = sub.add_parser("export", help="écrit input.txt et les fichiers golden (simulation VHDL)")
    pe.add_argument("path", help="chemin de l'image")
    pe.add_argument("-t", "--threshold", type=int, default=100)
    pe.add_argument("--size", type=int, nargs=2, metavar=("L", "H"), default=[128, 128],
                    help="taille de l'image exportée (défaut : 128 128)")
    pe.add_argument("--blur", action="store_true", help="flou gaussien avant l'export")
    pe.add_argument("--vectors-dir", default=DEFAULT_VEC_DIR)
    pe.add_argument("--results-dir", default=DEFAULT_RES_DIR)
    pe.set_defaults(func=run_export)

    pc = sub.add_parser("compare", help="compare la sortie VHDL au golden model")
    pc.add_argument("--width", type=int, help="défaut : meta.json")
    pc.add_argument("--height", type=int, help="défaut : meta.json")
    pc.add_argument("-t", "--threshold", type=int, default=None, help="défaut : meta.json")
    pc.add_argument("--vectors-dir", default=DEFAULT_VEC_DIR)
    pc.add_argument("--results-dir", default=DEFAULT_RES_DIR)
    pc.set_defaults(func=run_compare)

    pw = sub.add_parser("webcam", help="temps réel avec la webcam")
    pw.add_argument("-t", "--threshold", type=int, default=100)
    pw.add_argument("--blur", action="store_true", help="flou actif au départ")
    pw.add_argument("--cam", type=int, default=0, help="index de la caméra")
    pw.add_argument("--size", type=int, nargs=2, metavar=("L", "H"),
                    help="résolution demandée à la caméra")
    pw.add_argument("--window", type=int, default=30,
                    help="taille de la fenêtre glissante (images)")
    pw.set_defaults(func=run_webcam)
    return p


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
