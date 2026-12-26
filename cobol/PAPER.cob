       IDENTIFICATION DIVISION.
       PROGRAM-ID. PAPER.
      * Fanfold paper coming up out of the line printer: green bars
      * every three lines, sprocket holes down both edges, and on it
      * the lines NIGHTLY has printed, the newest at the bottom where
      * the paper comes out. When a line is printed the paper moves
      * up by one, smoothly: PAPER-FEED is how much of that line it
      * has still to go, and PAPER-LINES how many it has printed.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       78 LINES-SHOWN              VALUE 20.
       78 LINE-HEIGHT              VALUE 0.03.
       78 COLUMNS-SHOWN            VALUE 72.
       78 LEFT-MARGIN              VALUE 0.045.
       78 PRINT-WIDTH              VALUE 0.51.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 LINE-AT                  COMP-1.
       01 LINE-NO                  PIC S9(9) COMP-5.
       01 ROW-NO                   PIC S9(9) COMP-5.
       01 BAR                      COMP-1.
       01 HOLE                     COMP-1.
       01 INK-HERE                 COMP-1.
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
       COPY MACHINES.
      * What the printer has printed, the newest line first.
       01 PRINTOUT.
          05 PRINT-ROW OCCURS 20 TIMES PIC X(80).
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
           MOVE 0.85 TO ROUGHNESS
      *    How far up the paper this is, counted in lines from where
      *    it leaves the printer, as the paper moves.
           COMPUTE LINE-AT = V / LINE-HEIGHT - 0.35 + PAPER-FEED
           COMPUTE LINE-NO = FUNCTION INTEGER(LINE-AT)
           PERFORM COLOUR-THE-PAPER
           PERFORM PUNCH-THE-SPROCKET-HOLES
           IF HOLE = 0
               PERFORM PRINT-THE-LINE
           END-IF
           PERFORM LIGHT-THE-SURFACE
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * White, with a pale green bar every other three lines; the bar
      * stays with the paper, so it moves with it.
       COLOUR-THE-PAPER.
           COMPUTE BAR = FUNCTION MOD(PAPER-LINES - LINE-NO
                       + 6000, 6)
           IF BAR < 3 AND U > 0.03 AND U < 0.57
               MOVE 0.56 TO ALBEDO-R
               MOVE 0.70 TO ALBEDO-G
               MOVE 0.57 TO ALBEDO-B
           ELSE
               MOVE 0.78 TO ALBEDO-R
               MOVE 0.78 TO ALBEDO-G
               MOVE 0.74 TO ALBEDO-B
           END-IF
      *    The perforation where one sheet folds into the next.
           IF FUNCTION MOD(PAPER-LINES - LINE-NO + 6600, 66) = 0
              AND FUNCTION MOD(U, 0.012) < 0.006
              AND LINE-AT - LINE-NO < 0.08
               COMPUTE ALBEDO-R = ALBEDO-R * 0.6
               COMPUTE ALBEDO-G = ALBEDO-G * 0.6
               COMPUTE ALBEDO-B = ALBEDO-B * 0.6
           END-IF.

       PUNCH-THE-SPROCKET-HOLES.
           MOVE 0 TO HOLE
           IF U < 0.03 OR U > 0.57
               COMPUTE LENGTH-OF = FUNCTION MOD(LINE-AT * 0.5, 1)
                                 - 0.5
               IF U < 0.03
                   COMPUTE INK = (U - 0.015) / LINE-HEIGHT
               ELSE
                   COMPUTE INK = (U - 0.585) / LINE-HEIGHT
               END-IF
               IF INK * INK + LENGTH-OF * LENGTH-OF < 0.06
                   MOVE 1 TO HOLE
                   MOVE 0.01 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.2 TO OCCLUSION
               END-IF
           END-IF.

      * Ribbon ink: the letters a little ragged, as a hammer leaves
      * them, looked at four times a pixel so that they stay sharp.
       PRINT-THE-LINE.
           COMPUTE ROW-NO = LINE-NO + 1
           MOVE 0 TO INK-HERE
           IF ROW-NO >= 1 AND ROW-NO <= LINES-SHOWN
              AND U > LEFT-MARGIN AND U < LEFT-MARGIN + PRINT-WIDTH
               PERFORM LOOK-FOR-INK VARYING SAMPLE-NO FROM 0 BY 1
                       UNTIL SAMPLE-NO > 3
           END-IF
           COMPUTE INK-HERE = INK-HERE / 4
           COMPUTE ALBEDO-R = ALBEDO-R * (1 - 0.88 * INK-HERE)
           COMPUTE ALBEDO-G = ALBEDO-G * (1 - 0.86 * INK-HERE)
           COMPUTE ALBEDO-B = ALBEDO-B * (1 - 0.8 * INK-HERE).

       LOOK-FOR-INK.
           COMPUTE LETTER-X = (U - LEFT-MARGIN) / PRINT-WIDTH
                * COLUMNS-SHOWN + (FUNCTION MOD(SAMPLE-NO, 2) - 0.5)
                * 0.2
           COMPUTE LETTER-Y = (LINE-AT - LINE-NO - 0.2
                + (FUNCTION INTEGER(SAMPLE-NO / 2) - 0.5) * 0.06)
                / 0.62
           IF LETTER-Y > 0 AND LETTER-Y < 1
               CALL "DRAW-TEXT" USING PRINT-ROW(ROW-NO) LETTER INK
               COMPUTE INK-HERE = INK-HERE + INK
           END-IF.

       COPY ROOMLIGHT.
