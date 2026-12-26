#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include "system.h"
#include "io.h"
#include "altera_avalon_performance_counter.h"
#include "vectors.h"            /* W, H, T, img, ref_mag, ref_bin */

#define NOUT ((W - 2) * (H - 2))

/* Registres de sobel_avalon (adresses en mots) */
#define REG_CTRL   0
#define REG_THRESH 1
#define REG_PIXEL  2
#define REG_RESULT 3
#define REG_STATUS 4
#define REG_INFO   5

static uint8_t mag[NOUT], edg[NOUT];

static void sobel_sw(void)
{
    int k = 0;
    for (int i = 1; i < H - 1; i++) {
        for (int j = 1; j < W - 1; j++) {
            const uint8_t *a = &img[(i - 1) * W + j - 1];
            const uint8_t *b = a + W;
            const uint8_t *c = b + W;
            int gx = (a[2] + 2 * b[2] + c[2]) - (a[0] + 2 * b[0] + c[0]);
            int gy = (c[0] + 2 * c[1] + c[2]) - (a[0] + 2 * a[1] + a[2]);
            int m = abs(gx) + abs(gy);
            if (m > 255) m = 255;
            mag[k] = (uint8_t)m;
            edg[k] = (m > T) ? 255 : 0;
            k++;
        }
    }
}

#ifdef SOBEL_AVALON_0_BASE      /* absent du systeme sans accelerateur */
static int sobel_hw(void)
{
    int k = 0;
    IOWR(SOBEL_AVALON_0_BASE, REG_CTRL, 1);
    IOWR(SOBEL_AVALON_0_BASE, REG_THRESH, T);
    for (int i = 0; i < H; i++) {
        for (int j = 0; j < W; j++) {
            IOWR(SOBEL_AVALON_0_BASE, REG_PIXEL, img[i * W + j]);
            if (i >= 2 && j >= 2) {
                int timeout = 1000;
                while (!(IORD(SOBEL_AVALON_0_BASE, REG_STATUS) & 1))
                    if (--timeout == 0) return -1;
                uint32_t r = IORD(SOBEL_AVALON_0_BASE, REG_RESULT);
                mag[k] = r & 0xFF;
                edg[k] = (r >> 8) & 0xFF;
                k++;
            }
        }
    }
    return (IORD(SOBEL_AVALON_0_BASE, REG_STATUS) >> 1) & 1;  /* overrun */
}
#endif

static int count_diff(void)
{
    int d = 0;
    for (int k = 0; k < NOUT; k++) {
        d += (mag[k] != ref_mag[k]) + (edg[k] != ref_bin[k]);
        mag[k] = edg[k] = 0;
    }
    return d;
}

static unsigned long cycles(int section)
{
    return (unsigned long)perf_get_section_time((void *)PERF_0_BASE, section);
}

int main(void)
{
    PERF_RESET(PERF_0_BASE);
    PERF_START_MEASURING(PERF_0_BASE);

    PERF_BEGIN(PERF_0_BASE, 1);
    sobel_sw();
    PERF_END(PERF_0_BASE, 1);
    int diff_sw = count_diff();

#ifdef SOBEL_AVALON_0_BASE
    uint32_t info = IORD(SOBEL_AVALON_0_BASE, REG_INFO);
    if ((info & 0xFFFF) != W || (info >> 16) != H) {
        printf("Taille du materiel differente de l'image\n");
        return 1;
    }
    PERF_BEGIN(PERF_0_BASE, 2);
    int err = sobel_hw();
    PERF_END(PERF_0_BASE, 2);
    int diff_hw = count_diff();
#endif

    PERF_STOP_MEASURING(PERF_0_BASE);

    printf("SW : %lu cycles, %d differences\n", cycles(1), diff_sw);
#ifdef SOBEL_AVALON_0_BASE
    printf("HW : %lu cycles, %d differences, erreur=%d\n", cycles(2), diff_hw, err);
#endif
    return 0;
}
