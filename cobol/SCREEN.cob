       IDENTIFICATION DIVISION.
       PROGRAM-ID. SCREEN-GLASS.
      * The operator's console: a green screen in a cream case. It
      * shows what NIGHTLY has told the console, a line at a time,
      * the newest at the bottom, with the cursor waiting after it.
      * The glass bulges, the phosphor glows past its letters, and
      * the beam draws in lines you can see if you come close.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       78 ROWS-SHOWN               VALUE 16.
       78 COLUMNS-SHOWN            VALUE 40.
       01 PHOSPHOR                 COMP-1 VALUE 3.2.
          88 PHOSPHOR-RANGE        VALUE 0 THRU 12.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 SX                       COMP-1.
       01 SY                       COMP-1.
       01 BULGE                    COMP-1.
       01 CORNER                   COMP-1.
       01 ROW-AT                   COMP-1.
       01 ROW-NO                   PIC S9(9) COMP-5.
       01 BEAM                     COMP-1.
       01 LIGHT-HERE               COMP-1.
       01 SAMPLE-NO                PIC S9(9) COMP-5.
       01 LETTER.
          05 LETTER-X              COMP-1.
          05 LETTER-Y              COMP-1.
       01 INK                      COMP-1.
       01 LENGTH-OF                COMP-1.
       LINKAGE SECTION.
       COPY HALL.
       COPY SURFACE.
       COPY LIGHTS.
      * What the console shows, the oldest line first.
       01 CONSOLE-TEXT.
          05 CONSOLE-ROW OCCURS 16 TIMES PIC X(40).
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING SPOT FACING GRAIN TEXTURE-AT
                                COLOR-OUT.
       MAIN-LINE.
           MOVE TEX-U TO U
           MOVE TEX-V TO V
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B
           MOVE 1 TO OCCLUSION
      *    Where on the glass, from -1 to 1 each way.
           COMPUTE SX = (U - 0.23) / 0.175
           COMPUTE SY = (V - 0.215) / 0.14
           COMPUTE CORNER = FUNCTION MAX(FUNCTION ABS(SX) - 0.8, 0)
                 ** 2 + FUNCTION MAX(FUNCTION ABS(SY) - 0.75, 0) ** 2
           IF FUNCTION ABS(SX) < 1 AND FUNCTION ABS(SY) < 1
              AND CORNER < 0.04
               PERFORM DRAW-THE-GLASS
           ELSE
               PERFORM DRESS-THE-CASE
               PERFORM LIGHT-THE-SURFACE
           END-IF
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * Cream moulded plastic, darker in the recess round the glass.
       DRESS-THE-CASE.
           MOVE 0.55 TO ALBEDO-R
           MOVE 0.51 TO ALBEDO-G
           MOVE 0.43 TO ALBEDO-B
           MOVE 0.5 TO ROUGHNESS
           IF FUNCTION ABS(SX) < 1.1 AND FUNCTION ABS(SY) < 1.12
               MOVE 0.08 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.6 TO ROUGHNESS
               MOVE 0.5 TO OCCLUSION
           END-IF
           IF V < 0.03 AND U > 0.36 AND U < 0.4
      *        The power lamp.
               MOVE 1.5 TO GLOW-G
               MOVE 0.3 TO GLOW-R
           END-IF.

      * The phosphor. The beam is drawn a little bigger than the
      * letters, four looks to a pixel, and the glass on top of it
      * shines with the room.
       DRAW-THE-GLASS.
           COMPUTE BULGE = 1 + 0.06 * (SX * SX + SY * SY)
           COMPUTE ROW-AT = (0.93 - SY * BULGE * 0.93) / 1.86
                          * ROWS-SHOWN
           COMPUTE ROW-NO = FUNCTION INTEGER(ROW-AT)
           MOVE 0 TO LIGHT-HERE
           IF ROW-NO >= 0 AND ROW-NO < ROWS-SHOWN
               PERFORM LOOK-FOR-INK VARYING SAMPLE-NO FROM 0 BY 1
                       UNTIL SAMPLE-NO > 3
           END-IF
      *    The cursor, after the last line, blinking.
           IF ROW-NO = ROWS-SHOWN - 1 AND FUNCTION MOD(CLOCK, 1.06)
              < 0.55
               COMPUTE LETTER-X = (SX * BULGE * 0.92 + 0.92) / 1.84
                                * COLUMNS-SHOWN
               IF LETTER-X > 0 AND LETTER-X < 1
                   MOVE 4 TO LIGHT-HERE
               END-IF
           END-IF
           COMPUTE BEAM = 0.88 + 0.12 * FUNCTION COS(ROW-AT * 6.2832
                          * 3)
           COMPUTE GLOW-R = (0.06 + LIGHT-HERE * 0.08) * PHOSPHOR
                          * BEAM
           COMPUTE GLOW-G = (0.09 + LIGHT-HERE * 0.42) * PHOSPHOR
                          * BEAM
           COMPUTE GLOW-B = (0.06 + LIGHT-HERE * 0.12) * PHOSPHOR
                          * BEAM
           COMPUTE GLOW-R = GLOW-R * (1 - CORNER * 18)
           COMPUTE GLOW-G = GLOW-G * (1 - CORNER * 18)
           COMPUTE GLOW-B = GLOW-B * (1 - CORNER * 18)
           MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
           MOVE 0.05 TO ROUGHNESS
      *    The glass bulges toward the room.
           COMPUTE SN-X = SN-X + SX * 0.12 * GRAIN-X
           COMPUTE SN-Z = SN-Z + SX * 0.12 * GRAIN-Z
           COMPUTE SN-Y = SN-Y + SY * 0.12
           COMPUTE LENGTH-OF = FUNCTION SQRT(SN-X ** 2 + SN-Y ** 2
                                             + SN-Z ** 2)
           COMPUTE SN-X = SN-X / LENGTH-OF
           COMPUTE SN-Y = SN-Y / LENGTH-OF
           COMPUTE SN-Z = SN-Z / LENGTH-OF
           PERFORM LIGHT-THE-SURFACE.

       LOOK-FOR-INK.
           COMPUTE LETTER-X = (SX * BULGE * 0.92 + 0.92) / 1.84
                * COLUMNS-SHOWN + (FUNCTION MOD(SAMPLE-NO, 2) - 0.5)
                * 0.18
           COMPUTE LETTER-Y = (ROW-AT - ROW-NO
                + (FUNCTION INTEGER(SAMPLE-NO / 2)
                - 0.5) * 0.1 - 0.12) / 0.8
           COMPUTE LETTER-Y = 1 - LETTER-Y
           IF LETTER-X > 0 AND LETTER-X < COLUMNS-SHOWN
              AND LETTER-Y > 0 AND LETTER-Y < 1
               CALL "DRAW-TEXT" USING CONSOLE-ROW(ROW-NO + 1)
                    LETTER INK
               COMPUTE LIGHT-HERE = LIGHT-HERE + INK
           END-IF.

       COPY ROOMLIGHT.
