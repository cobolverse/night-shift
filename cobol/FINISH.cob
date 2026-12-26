       IDENTIFICATION DIVISION.
       PROGRAM-ID. FINISH.
      * The last step: the room, its glow on top, and then the film.
      * Bright light rolls off instead of clipping (ACES, as Krzysztof
      * Narkowicz fitted it), the lens lets the colours part a little
      * at its edges and darkens its corners, and the film has grain.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 GLOW-STRENGTH            COMP-1 VALUE 0.85.
          88 GLOW-STRENGTH-RANGE   VALUE 0 THRU 3.
       01 VIGNETTE                 COMP-1 VALUE 0.42.
          88 VIGNETTE-RANGE        VALUE 0 THRU 1.
       01 GRAIN-AMOUNT             COMP-1 VALUE 0.035.
          88 GRAIN-AMOUNT-RANGE    VALUE 0 THRU 0.2.
       01 FRINGE                   COMP-1 VALUE 1.6.
          88 FRINGE-RANGE          VALUE 0 THRU 8.
       78 SHRUNK-BY                VALUE 4.
       LOCAL-STORAGE SECTION.
       01 COL-NO                   PIC S9(9) COMP-5.
       01 ROW-NO                   PIC S9(9) COMP-5.
       01 GX                       COMP-1.
       01 GY                       COMP-1.
       01 G-COL                    PIC S9(9) COMP-5.
       01 G-ROW                    PIC S9(9) COMP-5.
       01 FX                       COMP-1.
       01 FY                       COMP-1.
       01 MID-X                    COMP-1.
       01 MID-Y                    COMP-1.
       01 FAR-OUT                  COMP-1.
       01 SHIFT                    PIC S9(9) COMP-5.
       01 LUCK                     COMP-1.
       01 C-R                      COMP-1.
       01 C-G                      COMP-1.
       01 C-B                      COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W              COMP-1.
          05 SCREEN-H              COMP-1.
          05 CLOCK                 COMP-1.
       01 ROOM.
          05 ROOM-ROW OCCURS 4096 TIMES.
             10 ROOM-DOT OCCURS 4096 TIMES.
                15 ROOM-R          COMP-1.
                15 ROOM-G          COMP-1.
                15 ROOM-B          COMP-1.
       01 GLOW-C.
          05 GLOW-ROW OCCURS 1024 TIMES.
             10 GLOW-DOT OCCURS 1024 TIMES.
                15 GLOW-R          COMP-1.
                15 GLOW-G          COMP-1.
                15 GLOW-B          COMP-1.
       01 PIXEL.
          05 PIXEL-X               COMP-1.
          05 PIXEL-Y               COMP-1.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING FRAME ROOM GLOW-C PIXEL COLOR-OUT.
       MAIN-LINE.
           COMPUTE COL-NO = FUNCTION INTEGER(PIXEL-X) + 1
           COMPUTE ROW-NO = FUNCTION INTEGER(PIXEL-Y) + 1
           COMPUTE MID-X = PIXEL-X / SCREEN-W * 2 - 1
           COMPUTE MID-Y = PIXEL-Y / SCREEN-H * 2 - 1
           COMPUTE FAR-OUT = MID-X * MID-X + MID-Y * MID-Y
      *    Red is bent a little more than blue, out at the edges.
           COMPUTE SHIFT = FUNCTION INTEGER(FAR-OUT * FRINGE
                         * SCREEN-H / 720 + 0.5)
           IF MID-X < 0
               COMPUTE SHIFT = 0 - SHIFT
           END-IF
           MOVE ROOM-G(ROW-NO, COL-NO) TO C-G
           COMPUTE G-COL = FUNCTION MIN(COL-NO + SHIFT, SCREEN-W)
           COMPUTE G-COL = FUNCTION MAX(G-COL, 1)
           MOVE ROOM-R(ROW-NO, G-COL) TO C-R
           COMPUTE G-COL = FUNCTION MIN(COL-NO - SHIFT, SCREEN-W)
           COMPUTE G-COL = FUNCTION MAX(G-COL, 1)
           MOVE ROOM-B(ROW-NO, G-COL) TO C-B
           PERFORM ADD-THE-GLOW
           PERFORM DEVELOP
           GOBACK.

      * The glow is a quarter the size: read it between its pixels.
       ADD-THE-GLOW.
           COMPUTE GX = PIXEL-X / SHRUNK-BY - 0.5
           COMPUTE GY = PIXEL-Y / SHRUNK-BY - 0.5
           COMPUTE G-COL = FUNCTION INTEGER(GX)
           COMPUTE G-ROW = FUNCTION INTEGER(GY)
           COMPUTE FX = GX - G-COL
           COMPUTE FY = GY - G-ROW
           COMPUTE G-COL = FUNCTION MAX(G-COL, 0) + 1
           COMPUTE G-ROW = FUNCTION MAX(G-ROW, 0) + 1
           COMPUTE C-R = C-R + GLOW-STRENGTH * (
               (GLOW-R(G-ROW, G-COL) * (1 - FX)
                + GLOW-R(G-ROW, G-COL + 1) * FX) * (1 - FY)
             + (GLOW-R(G-ROW + 1, G-COL) * (1 - FX)
                + GLOW-R(G-ROW + 1, G-COL + 1) * FX) * FY)
           COMPUTE C-G = C-G + GLOW-STRENGTH * (
               (GLOW-G(G-ROW, G-COL) * (1 - FX)
                + GLOW-G(G-ROW, G-COL + 1) * FX) * (1 - FY)
             + (GLOW-G(G-ROW + 1, G-COL) * (1 - FX)
                + GLOW-G(G-ROW + 1, G-COL + 1) * FX) * FY)
           COMPUTE C-B = C-B + GLOW-STRENGTH * (
               (GLOW-B(G-ROW, G-COL) * (1 - FX)
                + GLOW-B(G-ROW, G-COL + 1) * FX) * (1 - FY)
             + (GLOW-B(G-ROW + 1, G-COL) * (1 - FX)
                + GLOW-B(G-ROW + 1, G-COL + 1) * FX) * FY).

       DEVELOP.
           COMPUTE C-R = FUNCTION MAX(C-R, 0)
           COMPUTE C-G = FUNCTION MAX(C-G, 0)
           COMPUTE C-B = FUNCTION MAX(C-B, 0)
           COMPUTE C-R = C-R * (2.51 * C-R + 0.03)
                 / (C-R * (2.43 * C-R + 0.59) + 0.14)
           COMPUTE C-G = C-G * (2.51 * C-G + 0.03)
                 / (C-G * (2.43 * C-G + 0.59) + 0.14)
           COMPUTE C-B = C-B * (2.51 * C-B + 0.03)
                 / (C-B * (2.43 * C-B + 0.59) + 0.14)
           COMPUTE FAR-OUT = 1 - VIGNETTE * FAR-OUT * 0.5
           COMPUTE LUCK = FUNCTION SIN(PIXEL-X * 12.9898
                 + PIXEL-Y * 78.233 + FUNCTION MOD(CLOCK, 7) * 37.719)
                 * 43758.5453
           COMPUTE LUCK = (LUCK - FUNCTION INTEGER(LUCK) - 0.5)
                        * GRAIN-AMOUNT
           COMPUTE OUT-R = FUNCTION MIN(C-R * FAR-OUT, 1) ** 0.4545
                         + LUCK
           COMPUTE OUT-G = FUNCTION MIN(C-G * FAR-OUT, 1) ** 0.4545
                         + LUCK
           COMPUTE OUT-B = FUNCTION MIN(C-B * FAR-OUT, 1) ** 0.4545
                         + LUCK.
