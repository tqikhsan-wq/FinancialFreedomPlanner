"""
Paket Engine - Financial Freedom Planner
Berisi mesin optimasi portofolio Markowitz, simulasi compounding dividen,
dan simulasi Monte Carlo berbasis data historis asli dan prediksi ML.
"""

from .markowitz import (
    ASET_INVESTASI,
    PROFIL_RISIKO,
    muat_data_aset,
    optimasi_markowitz,
    optimasi_semua_profil,
)
from .simulator import (
    bandingkan_compounding,
    cari_setoran_target_peluang,
    simulasi_bulanan,
    simulasi_monte_carlo,
)

__all__ = [
    "ASET_INVESTASI",
    "PROFIL_RISIKO",
    "muat_data_aset",
    "optimasi_markowitz",
    "optimasi_semua_profil",
    "simulasi_bulanan",
    "bandingkan_compounding",
    "simulasi_monte_carlo",
    "cari_setoran_target_peluang",
]
