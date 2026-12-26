       IDENTIFICATION DIVISION.
       PROGRAM-ID. PANEL.
      * The front of a frame of the processor, and its lamps. Every
      * frame has eight rows of sixteen lamps, and each lamp is a bit
      * of what the job has in core: the card it has just read, in
      * EBCDIC, as a machine of 1974 would hold it, and how far the
      * job has got. LAMPS says how bright each one is; a lamp is a
      * filament, so it fades rather than going out at once.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       78 LAMP-PITCH-U             VALUE 0.048.
       78 LAMP-PITCH-V             VALUE 0.054.
       78 LAMP-SIZE                VALUE 0.0125.
       01 NAME-PLATE               PIC X(16) VALUE
          "NIGHT SHIFT 7400".
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 TAG                      PIC S9(9) COMP-5.
       01 FRAME-NO                 PIC S9(9) COMP-5.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 LAMP-COL                 COMP-1.
       01 LAMP-LINE                COMP-1.
       01 COL-NO                   PIC S9(9) COMP-5.
       01 LINE-NO                  PIC S9(9) COMP-5.
       01 DX                       COMP-1.
       01 DY                       COMP-1.
       01 DIST                     COMP-1.
       01 LIT                      COMP-1.
       01 HALO                     COMP-1.
       01 LENGTH-OF                COMP-1.
       01 SWITCH-UP                COMP-1.
       01 LETTER.
          05 LETTER-X              COMP-1.
          05 LETTER-Y              COMP-1.
       01 INK                      COMP-1.
       LINKAGE SECTION.
       COPY HALL.
       COPY SURFACE.
       COPY LIGHTS.
       COPY MACHINES.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING SPOT FACING GRAIN TEXTURE-AT
                                COLOR-OUT.
       MAIN-LINE.
           COMPUTE TAG = GRAIN-W + 0.5
           COMPUTE FRAME-NO = TAG / 16
           MOVE TEX-U TO U
           MOVE TEX-V TO V
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
      *    The processor's blue, glossy.
           MOVE 0.025 TO ALBEDO-R
           MOVE 0.07 TO ALBEDO-G
           MOVE 0.21 TO ALBEDO-B
           MOVE 0.26 TO ROUGHNESS
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B
           MOVE 1 TO OCCLUSION
           EVALUATE TRUE
               WHEN V > 1.06 AND V < 1.54 AND U > 0.04 AND U < 0.86
                   PERFORM DRESS-THE-LAMPS
               WHEN V > 0.9 AND V < 1.02 AND U > 0.04 AND U < 0.86
                   PERFORM DRESS-THE-SWITCHES
               WHEN V > 1.6 AND V < 1.7
                   PERFORM DRESS-THE-NAME-STRIP
               WHEN V < 0.07
                   MOVE 0.015 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.7 TO ROUGHNESS
               WHEN OTHER
                   PERFORM DRESS-THE-DOORS
           END-EVALUATE
           PERFORM LIGHT-THE-SURFACE
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * A black faceplate, a grid of lamps in it, and a white line
      * every four lamps, as an engineer reads a word in hex.
       DRESS-THE-LAMPS.
           MOVE 0.012 TO ALBEDO-R ALBEDO-G ALBEDO-B
           MOVE 0.35 TO ROUGHNESS
           COMPUTE LAMP-COL = (U - 0.066) / LAMP-PITCH-U
           COMPUTE LAMP-LINE = (1.51 - V) / LAMP-PITCH-V
           COMPUTE COL-NO = FUNCTION INTEGER(LAMP-COL + 0.5)
           COMPUTE LINE-NO = FUNCTION INTEGER(LAMP-LINE + 0.5)
           COMPUTE DX = (LAMP-COL - COL-NO) * LAMP-PITCH-U
           COMPUTE DY = (LAMP-LINE - LINE-NO) * LAMP-PITCH-V
           COMPUTE DIST = FUNCTION SQRT(DX * DX + DY * DY)
           IF COL-NO >= 0 AND COL-NO < 16 AND LINE-NO >= 0
              AND LINE-NO < 8
               MOVE LAMP-GLOW(LINE-NO + 1,
                    (FRAME-NO - 1) * 16 + COL-NO + 1) TO LIT
               IF DIST < LAMP-SIZE
      *            The lens: amber glass, and the filament behind.
                   COMPUTE HALO = 1 - DIST / LAMP-SIZE
                   MOVE 0.18 TO ALBEDO-R
                   MOVE 0.1 TO ALBEDO-G
                   MOVE 0.04 TO ALBEDO-B
                   MOVE 0.12 TO ROUGHNESS
                   COMPUTE GLOW-R = LIT * (5 + 9 * HALO * HALO)
                   COMPUTE GLOW-G = LIT * (3.3 + 6.6 * HALO * HALO)
                   COMPUTE GLOW-B = LIT * (1.2 + 3.2 * HALO * HALO)
               ELSE
                   IF DIST < LAMP-SIZE + 0.004
      *                A chrome bezel round each lens.
                       MOVE 0.5 TO ALBEDO-R ALBEDO-G ALBEDO-B
                       MOVE 1 TO METALNESS
                       MOVE 0.25 TO ROUGHNESS
                   ELSE
      *                Light from the lamp on the faceplate round it.
                       COMPUTE HALO = LIT * 0.12 * FUNCTION EXP(0
                                    - (DIST - LAMP-SIZE) * 160)
                       COMPUTE GLOW-R = HALO
                       COMPUTE GLOW-G = HALO * 0.6
                       COMPUTE GLOW-B = HALO * 0.2
                   END-IF
               END-IF
           END-IF
           IF FUNCTION ABS(DX) > LAMP-PITCH-U / 2 - 0.0015
              AND FUNCTION MOD(COL-NO, 4) = 0 AND COL-NO > 0
              AND COL-NO < 16 AND DX < 0
               MOVE 0.55 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.5 TO ROUGHNESS
           END-IF.

      * A row of toggle switches, set to the address the operator
      * last keyed in, and big buttons on the first frame.
       DRESS-THE-SWITCHES.
           MOVE 0.03 TO ALBEDO-R ALBEDO-G ALBEDO-B
           MOVE 0.4 TO ROUGHNESS
           COMPUTE LAMP-COL = (U - 0.066) / LAMP-PITCH-U
           COMPUTE COL-NO = FUNCTION INTEGER(LAMP-COL + 0.5)
           COMPUTE DX = (LAMP-COL - COL-NO) * LAMP-PITCH-U
           IF FRAME-NO = 1 AND U < 0.4
               COMPUTE DX = FUNCTION MOD(U - 0.06, 0.11) - 0.04
               COMPUTE DY = V - 0.96
               COMPUTE DIST = FUNCTION SQRT(DX * DX + DY * DY)
               IF DIST < 0.03 AND U < 0.39
                   EVALUATE TRUE
                       WHEN U < 0.17
                           MOVE 0.05 TO ALBEDO-R ALBEDO-B
                           MOVE 0.35 TO ALBEDO-G
                           COMPUTE GLOW-G = 1.4 * JOB-BUSY
                           COMPUTE GLOW-R = 0.2 * JOB-BUSY
                       WHEN U < 0.28
                           MOVE 0.5 TO ALBEDO-R
                           MOVE 0.04 TO ALBEDO-G ALBEDO-B
                       WHEN OTHER
                           MOVE 0.7 TO ALBEDO-R ALBEDO-G
                           MOVE 0.62 TO ALBEDO-B
                   END-EVALUATE
                   MOVE 0.3 TO ROUGHNESS
               END-IF
           ELSE
               IF FUNCTION ABS(DX) < 0.006 AND COL-NO >= 0
                  AND COL-NO < 16
                   COMPUTE SWITCH-UP = FUNCTION MOD(COL-NO * 1103
                                  + FRAME-NO * 2269 + 37, 4093)
                   COMPUTE SWITCH-UP = FUNCTION MOD(SWITCH-UP
                       * SWITCH-UP + COL-NO * 17, 4093) / 4093
                   IF (SWITCH-UP > 0.5 AND V > 0.955)
                      OR (SWITCH-UP <= 0.5 AND V < 0.965)
                       MOVE 0.75 TO ALBEDO-R ALBEDO-G
                       MOVE 0.7 TO ALBEDO-B
                       MOVE 0.25 TO ROUGHNESS
                   END-IF
               END-IF
           END-IF.

      * A brushed strip at the top, the machine's number on frame 1.
       DRESS-THE-NAME-STRIP.
           MOVE 0.55 TO ALBEDO-R ALBEDO-G
           MOVE 0.57 TO ALBEDO-B
           MOVE 1 TO METALNESS
           COMPUTE ROUGHNESS = 0.3 + 0.08 * FUNCTION SIN(U * 900)
           IF FRAME-NO = 1 AND U > 0.06 AND U < 0.62
               COMPUTE LETTER-X = (U - 0.06) / 0.035
               COMPUTE LETTER-Y = (V - 1.622) / 0.056
               IF LETTER-Y > 0 AND LETTER-Y < 1
                   CALL "DRAW-TEXT" USING NAME-PLATE LETTER INK
                   IF INK = 1
                       MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
                       MOVE 0 TO METALNESS
                       MOVE 0.5 TO ROUGHNESS
                   END-IF
               END-IF
           END-IF.

      * Doors with seams, and a chrome handle on each.
       DRESS-THE-DOORS.
           IF FUNCTION ABS(U - 0.45) < 0.002 AND V < 0.88
               MOVE 0.005 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.4 TO OCCLUSION
           END-IF
           IF FUNCTION ABS(U - 0.41) < 0.008 AND V > 0.45 AND V < 0.6
               MOVE 0.7 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 1 TO METALNESS
               MOVE 0.2 TO ROUGHNESS
           END-IF.

       COPY ROOMLIGHT.
