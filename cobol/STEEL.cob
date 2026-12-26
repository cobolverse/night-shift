       IDENTIFICATION DIVISION.
       PROGRAM-ID. STEEL.
      * Painted steel: the sides, backs and tops of every machine.
      * The paint is chosen by the kind of machine, which comes in
      * GRAIN-W as BUILD tagged it (sixteen to a machine, plus the
      * kind). The paint has a fine orange peel, the panels have
      * seams, the sides have vents, and the kick plate is dark.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 TAG                      PIC S9(9) COMP-5.
       01 KIND                     PIC S9(9) COMP-5.
       01 ACROSS-M                 COMP-1.
       01 UP-M                     COMP-1.
       01 PEEL                     COMP-1.
       01 SLOT                     COMP-1.
       01 LENGTH-OF                COMP-1.
       01 GRAIN-LINE               COMP-1.
       LINKAGE SECTION.
       COPY HALL.
       COPY SURFACE.
       COPY LIGHTS.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING SPOT FACING GRAIN TEXTURE-AT
                                COLOR-OUT.
       MAIN-LINE.
           COMPUTE TAG = GRAIN-W + 0.5
           COMPUTE KIND = FUNCTION MOD(TAG, 16)
           MOVE TEX-U TO ACROSS-M
           MOVE TEX-V TO UP-M
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           PERFORM CHOOSE-THE-PAINT
           IF SN-Y > 0.7
               PERFORM DRESS-A-TOP
           ELSE
               PERFORM DRESS-A-SIDE
           END-IF
           PERFORM PEEL-THE-PAINT
           PERFORM LIGHT-THE-SURFACE
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * The colours of 1974.
       CHOOSE-THE-PAINT.
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B
           MOVE 1 TO OCCLUSION
           MOVE 0.42 TO ROUGHNESS
           EVALUATE KIND
      *        Tape drives: putty, the colour of a filing cabinet.
               WHEN 1 MOVE 0.50 TO ALBEDO-R
                      MOVE 0.47 TO ALBEDO-G
                      MOVE 0.40 TO ALBEDO-B
      *        The processor: a deep, glossy blue.
               WHEN 2 MOVE 0.025 TO ALBEDO-R
                      MOVE 0.07 TO ALBEDO-G
                      MOVE 0.21 TO ALBEDO-B
                      MOVE 0.28 TO ROUGHNESS
      *        Disk drives: burnt orange.
               WHEN 3 MOVE 0.48 TO ALBEDO-R
                      MOVE 0.13 TO ALBEDO-G
                      MOVE 0.03 TO ALBEDO-B
                      MOVE 0.34 TO ROUGHNESS
      *        Printers: cream.
               WHEN 4 MOVE 0.62 TO ALBEDO-R
                      MOVE 0.58 TO ALBEDO-G
                      MOVE 0.48 TO ALBEDO-B
      *        The desk: grey steel.
               WHEN 5 MOVE 0.20 TO ALBEDO-R
                      MOVE 0.21 TO ALBEDO-G
                      MOVE 0.22 TO ALBEDO-B
      *        The card reader: the processor's blue.
               WHEN OTHER
                      MOVE 0.03 TO ALBEDO-R
                      MOVE 0.08 TO ALBEDO-G
                      MOVE 0.22 TO ALBEDO-B
           END-EVALUATE.

      * A top: the same paint, a little dusty. The desk's top is a
      * walnut laminate, worn where the operator's arms rest.
       DRESS-A-TOP.
           IF KIND = 5
               COMPUTE GRAIN-LINE = FUNCTION SIN(ACROSS-M * 9
                     + FUNCTION SIN(UP-M * 31 + ACROSS-M * 3) * 1.4
                     + UP-M * 0.7) * 0.5 + 0.5
               COMPUTE ALBEDO-R = 0.16 + 0.07 * GRAIN-LINE
               COMPUTE ALBEDO-G = 0.085 + 0.04 * GRAIN-LINE
               COMPUTE ALBEDO-B = 0.04 + 0.02 * GRAIN-LINE
               COMPUTE ROUGHNESS = 0.32 + 0.2 * GRAIN-LINE
           ELSE
               COMPUTE ALBEDO-R = ALBEDO-R * 0.92
               COMPUTE ALBEDO-G = ALBEDO-G * 0.92
               COMPUTE ALBEDO-B = ALBEDO-B * 0.92
               COMPUTE ROUGHNESS = ROUGHNESS + 0.1
           END-IF.

      * A side or a back: seams every half metre, vents low down,
      * and a dark kick plate at the floor.
       DRESS-A-SIDE.
           IF FUNCTION MOD(ACROSS-M + 0.25, 0.5) < 0.004
               COMPUTE ALBEDO-R = ALBEDO-R * 0.25
               COMPUTE ALBEDO-G = ALBEDO-G * 0.25
               COMPUTE ALBEDO-B = ALBEDO-B * 0.25
               MOVE 0.4 TO OCCLUSION
           END-IF
           IF UP-M > 0.18 AND UP-M < 0.42 AND KIND < 4
               COMPUTE SLOT = FUNCTION MOD(UP-M, 0.022)
               IF SLOT < 0.008 AND FUNCTION MOD(ACROSS-M + 0.25, 0.5)
                  > 0.06 AND FUNCTION MOD(ACROSS-M + 0.25, 0.5) < 0.44
                   MOVE 0.006 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.1 TO OCCLUSION
                   MOVE 0.9 TO ROUGHNESS
               END-IF
           END-IF
           IF UP-M < 0.07
               MOVE 0.018 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.7 TO ROUGHNESS
               COMPUTE OCCLUSION = 0.3 + UP-M * 5
           END-IF.

      * Orange peel: the paint is not quite flat, so its highlights
      * are not quite sharp.
       PEEL-THE-PAINT.
           COMPUTE PEEL = FUNCTION SIN(SPOT-X * 173 + SPOT-Y * 61)
                        * FUNCTION SIN(SPOT-Z * 149 - SPOT-Y * 97)
           COMPUTE SN-X = SN-X + PEEL * 0.012
           COMPUTE SN-Z = SN-Z - PEEL * 0.012
           COMPUTE LENGTH-OF = FUNCTION SQRT(SN-X ** 2 + SN-Y ** 2
                                             + SN-Z ** 2)
           COMPUTE SN-X = SN-X / LENGTH-OF
           COMPUTE SN-Y = SN-Y / LENGTH-OF
           COMPUTE SN-Z = SN-Z / LENGTH-OF.

       COPY ROOMLIGHT.
