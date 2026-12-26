"""Modèle de référence Sobel (NumPy) : corrélation valid, L1 saturée, seuil strict."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Literal

import numpy as np
from numpy.typing import NDArray

Image = NDArray[np.uint8]
Grad = NDArray[np.int32]

PIXEL_MAX = 255

KX: Grad = np.array([[-1, 0, 1],
                     [-2, 0, 2],
                     [-1, 0, 1]], dtype=np.int32)
KY: Grad = np.array([[-1, -2, -1],
                     [0, 0, 0],
                     [1, 2, 1]], dtype=np.int32)
KX.setflags(write=False)
KY.setflags(write=False)


@dataclass(frozen=True)
class SobelResult:
    gx: Grad                   
    gy: Grad                   
    mag: NDArray[Any]          
    edges: Image               
    norm: str                  


def check_image(img: Image) -> None:
    if not isinstance(img, np.ndarray) or img.ndim != 2:
        raise ValueError("L'image doit être un tableau 2D (niveaux de gris).")
    if img.dtype != np.uint8:
        raise TypeError(f"L'image doit être en uint8, pas {img.dtype}.")
    if min(img.shape) < 3:
        raise ValueError(f"Image trop petite pour un noyau 3x3 : {img.shape}.")


def convolve2d_valid(img: Image, kernel: Grad) -> Grad:
    
    kh, kw = kernel.shape
    h, w = img.shape
    if h < kh or w < kw:
        raise ValueError("L'image est plus petite que le noyau.")
    src = img.astype(np.int32)
    oh, ow = h - kh + 1, w - kw + 1
    out = np.zeros((oh, ow), dtype=np.int32)
    for i in range(kh):
        for j in range(kw):
            k = int(kernel[i, j])
            if k != 0:  
                out += k * src[i:i + oh, j:j + ow]
    return out


def compute_gradients(img: Image) -> tuple[Grad, Grad]:
    check_image(img)
    return convolve2d_valid(img, KX), convolve2d_valid(img, KY)



def magnitude_l1(gx: Grad, gy: Grad, saturate: bool = True) -> Grad:
    """Norme L1 : |Gx| + |Gy|. Max 2040 sans saturation, 255 avec."""
    mag = np.abs(gx) + np.abs(gy)
    return np.minimum(mag, PIXEL_MAX) if saturate else mag


def magnitude_l2(gx: Grad, gy: Grad, saturate: bool = True) -> NDArray[np.float64]:
    """Norme euclidienne exacte : sqrt(Gx^2 + Gy^2), en float64."""
    mag = np.sqrt(gx.astype(np.float64) ** 2 + gy.astype(np.float64) ** 2)
    return np.minimum(mag, PIXEL_MAX) if saturate else mag


def binarize(mag: NDArray[Any], threshold: int) -> Image:
    """255 si mag > threshold (strict), sinon 0."""
    return np.where(mag > threshold, PIXEL_MAX, 0).astype(np.uint8)


def sobel(img: Image, threshold: int,
          norm: Literal["l1", "l2"] = "l1",
          saturate: bool = True) -> SobelResult:
    
    if not 0 <= threshold <= PIXEL_MAX:
        raise ValueError(f"Le seuil doit être dans [0, 255] (reçu : {threshold}).")
    if norm not in ("l1", "l2"):
        raise ValueError(f"Norme inconnue : {norm!r} (attendu : 'l1' ou 'l2').")
    gx, gy = compute_gradients(img)
    mag = (magnitude_l1 if norm == "l1" else magnitude_l2)(gx, gy, saturate)
    return SobelResult(gx, gy, mag, binarize(mag, threshold), norm)

def compare_norms(gx: Grad, gy: Grad, threshold: int) -> dict[str, float]:
    m1 = magnitude_l1(gx, gy).astype(np.float64)
    m2 = magnitude_l2(gx, gy)
    d = np.abs(m1 - m2)
    e1, e2 = binarize(m1, threshold), binarize(m2, threshold)
    return {
        "max_abs": float(d.max()),
        "mean_abs": float(d.mean()),
        "nb_edge_diff": int(np.count_nonzero(e1 != e2)),
    }


def compare_images(a: NDArray[Any], b: NDArray[Any]) -> dict[str, float]:
    if a.shape != b.shape:
        raise ValueError(f"Tailles différentes : {a.shape} et {b.shape}.")
    diff = a.astype(np.int64) - b.astype(np.int64)
    mse = float(np.mean(diff ** 2))
    psnr = float("inf") if mse == 0 else 10 * np.log10(PIXEL_MAX ** 2 / mse)
    return {
        "nb_diff": int(np.count_nonzero(diff)),
        "max_abs": int(np.abs(diff).max()),
        "mse": mse,
        "psnr": psnr,
    }
