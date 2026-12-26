       IDENTIFICATION DIVISION.
       PROGRAM-ID. TAPE.
      * The front of a tape drive. Two reels behind a glass door,
      * the one the job reads from on the left; under them the
      * vacuum columns, where the tape hangs in a loop that rises and
      * falls as the reels start and stop; at the top, the lamps.
      * Which drive this is comes in GRAIN-W, and how far its reels
      * have turned comes from REELS, as the job moves them.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       78 REEL-SIZE                VALUE 0.152.
       78 HUB-SIZE                 VALUE 0.046.
      * A lamp inside the door, over the reels, so the operator can
      * see how much tape is left.
       01 INSIDE-LAMP              COMP-1 VALUE 0.5.
          88 INSIDE-LAMP-RANGE     VALUE 0 THRU 3.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 TAG                      PIC S9(9) COMP-5.
       01 DRIVE-NO                 PIC S9(9) COMP-5.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 DX                       COMP-1.
       01 DY                       COMP-1.
       01 RADIUS                   COMP-1.
       01 ANGLE                    COMP-1.
       01 TURN                     COMP-1.
       01 FULL                     COMP-1.
       01 PACK                     COMP-1.
       01 SPOKE                    COMP-1.
       01 IN-GLASS                 PIC S9(4) COMP-5.
       01 LOOP-AT                  COMP-1.
       01 BEHIND.
          05 BEHIND-R              COMP-1.
          05 BEHIND-G              COMP-1.
          05 BEHIND-B              COMP-1.
       01 LENGTH-OF                COMP-1.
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
           COMPUTE DRIVE-NO = TAG / 16
           MOVE TEX-U TO U
           MOVE TEX-V TO V
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
      *    Putty paint, unless something else is here.
           MOVE 0.50 TO ALBEDO-R
           MOVE 0.47 TO ALBEDO-G
           MOVE 0.40 TO ALBEDO-B
           MOVE 0.4 TO ROUGHNESS
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B IN-GLASS
           MOVE 1 TO OCCLUSION
           EVALUATE TRUE
               WHEN V > 1.72
                   PERFORM DRESS-THE-LAMP-STRIP
               WHEN V > 0.99 AND V < 1.70 AND U > 0.05 AND U < 0.77
                   MOVE 1 TO IN-GLASS
                   PERFORM DRESS-THE-REELS
               WHEN V > 0.5 AND V < 0.95 AND U > 0.2 AND U < 0.62
                   MOVE 1 TO IN-GLASS
                   PERFORM DRESS-THE-COLUMNS
               WHEN OTHER
                   PERFORM DRESS-THE-DOOR
           END-EVALUATE
           PERFORM LIGHT-THE-SURFACE
           IF IN-GLASS = 1
               PERFORM LIGHT-THE-INSIDE
               PERFORM LOOK-THROUGH-THE-GLASS
           END-IF
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * Three lamps at the top: READY, SELECT and FILE PROTECT.
       DRESS-THE-LAMP-STRIP.
           MOVE 0.06 TO ALBEDO-R ALBEDO-G ALBEDO-B
           MOVE 0.3 TO ROUGHNESS
           IF V > 1.77 AND V < 1.82
               COMPUTE DX = FUNCTION MOD(U - 0.1, 0.12)
               IF U > 0.1 AND U < 0.46 AND DX < 0.07
                   MOVE 0.6 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.2 TO ROUGHNESS
                   EVALUATE TRUE
                       WHEN U < 0.22
                           MOVE 2.4 TO GLOW-R GLOW-G
                           MOVE 1.9 TO GLOW-B
                       WHEN U < 0.34
                           COMPUTE GLOW-R = 2.6 * FUNCTION MIN(1,
                               FUNCTION ABS(TAPE-LOOP(DRIVE-NO)) * 6)
                           COMPUTE GLOW-G = GLOW-R * 0.85
                           COMPUTE GLOW-B = GLOW-R * 0.5
                       WHEN OTHER
                           IF FUNCTION MOD(DRIVE-NO, 3) = 0
                               MOVE 2.2 TO GLOW-R
                               MOVE 0.25 TO GLOW-G GLOW-B
                           END-IF
                   END-EVALUATE
               END-IF
           END-IF.

      * The reels: a hub, the tape wound on it, and a flange you can
      * see the tape through. The left one empties onto the right.
       DRESS-THE-REELS.
           MOVE 0.025 TO ALBEDO-R
           MOVE 0.026 TO ALBEDO-G
           MOVE 0.028 TO ALBEDO-B
           MOVE 0.6 TO ROUGHNESS
           IF U < 0.41
               COMPUTE DX = U - 0.215
               MOVE SUPPLY-TURN(DRIVE-NO) TO TURN
               MOVE SUPPLY-FULL(DRIVE-NO) TO FULL
           ELSE
               COMPUTE DX = U - 0.605
               MOVE TAKE-UP-TURN(DRIVE-NO) TO TURN
               COMPUTE FULL = 1 - SUPPLY-FULL(DRIVE-NO)
           END-IF
           COMPUTE DY = V - 1.37
           COMPUTE RADIUS = FUNCTION SQRT(DX * DX + DY * DY)
           IF RADIUS < REEL-SIZE
               PERFORM FIND-THE-ANGLE
               COMPUTE PACK = HUB-SIZE + 0.012
                            + (REEL-SIZE - HUB-SIZE - 0.02) * FULL
               COMPUTE SPOKE = FUNCTION COS((ANGLE - TURN) * 3)
               EVALUATE TRUE
                   WHEN RADIUS < 0.012
                       MOVE 0.7 TO ALBEDO-R ALBEDO-G ALBEDO-B
                       MOVE 1 TO METALNESS
                       MOVE 0.25 TO ROUGHNESS
                   WHEN RADIUS < HUB-SIZE
      *                The hub, with three slots that show it turn.
                       MOVE 0.62 TO ALBEDO-R ALBEDO-G
                       MOVE 0.64 TO ALBEDO-B
                       MOVE 1 TO METALNESS
                       MOVE 0.3 TO ROUGHNESS
                       IF SPOKE > 0.7 AND RADIUS > 0.022
                           MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
                           MOVE 0 TO METALNESS
                       END-IF
                   WHEN RADIUS < PACK
      *                Brown oxide tape, wound in faint rings.
                       COMPUTE ALBEDO-R = 0.09 + 0.02
                           * FUNCTION SIN(RADIUS * 900)
                       COMPUTE ALBEDO-G = 0.05 + 0.01
                           * FUNCTION SIN(RADIUS * 900)
                       MOVE 0.03 TO ALBEDO-B
                       MOVE 0.25 TO ROUGHNESS
                       IF SPOKE < 0.5
                           COMPUTE ALBEDO-R = ALBEDO-R * 0.75
                           COMPUTE ALBEDO-G = ALBEDO-G * 0.75
                       END-IF
                   WHEN OTHER
      *                The flange: blue plastic, windowed by spokes.
                       IF SPOKE < 0.5 OR RADIUS > REEL-SIZE - 0.008
                           MOVE 0.04 TO ALBEDO-R
                           MOVE 0.16 TO ALBEDO-G
                           MOVE 0.42 TO ALBEDO-B
                           MOVE 0.3 TO ROUGHNESS
                       END-IF
               END-EVALUATE
           END-IF
      *    The head, between the reels, where the tape is read.
           IF V > 1.02 AND V < 1.12 AND U > 0.35 AND U < 0.47
               MOVE 0.45 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 1 TO METALNESS
               MOVE 0.35 TO ROUGHNESS
           END-IF.

      * The angle of DX, DY, all the way round: ATAN, put in its
      * quarter.
       FIND-THE-ANGLE.
           IF FUNCTION ABS(DX) < 0.00001
               COMPUTE ANGLE = FUNCTION PI / 2 * FUNCTION SIGN(DY)
           ELSE
               COMPUTE ANGLE = FUNCTION ATAN(DY / DX)
               IF DX < 0
                   COMPUTE ANGLE = ANGLE + FUNCTION PI
               END-IF
           END-IF.

      * Two columns where the tape hangs in a loop, held by vacuum.
      * The loop rises as a reel takes tape in and falls as it lets
      * it out, so the reels needn't start and stop at once.
       DRESS-THE-COLUMNS.
           MOVE 0.11 TO ALBEDO-R ALBEDO-G
           MOVE 0.12 TO ALBEDO-B
           MOVE 0.5 TO ROUGHNESS
           IF U < 0.41
               COMPUTE DX = (U - 0.305) / 0.05
               COMPUTE LOOP-AT = 0.72 + TAPE-LOOP(DRIVE-NO) * 0.16
           ELSE
               COMPUTE DX = (U - 0.515) / 0.05
               COMPUTE LOOP-AT = 0.72 - TAPE-LOOP(DRIVE-NO) * 0.16
           END-IF
           IF FUNCTION ABS(DX) < 1
               MOVE 0.18 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.15 TO ROUGHNESS
      *        The two runs of tape down the walls of the column,
      *        and the bend at the bottom.
               COMPUTE DY = V - LOOP-AT
               IF DY > 0 AND FUNCTION ABS(DX) > 0.84
                   PERFORM BROWN-TAPE
               END-IF
               IF DY <= 0 AND DY > -0.05
                   COMPUTE RADIUS = FUNCTION SQRT(DX * DX
                                  + (DY / 0.05) ** 2)
                   IF RADIUS > 0.84 AND RADIUS < 1
                       PERFORM BROWN-TAPE
                   END-IF
               END-IF
           END-IF.

       BROWN-TAPE.
           MOVE 0.11 TO ALBEDO-R
           MOVE 0.06 TO ALBEDO-G
           MOVE 0.03 TO ALBEDO-B
           MOVE 0.3 TO ROUGHNESS.

      * The door below: a seam, a recessed handle, a name plate.
       DRESS-THE-DOOR.
           IF V < 0.07
               MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.7 TO ROUGHNESS
           END-IF
           IF FUNCTION ABS(V - 0.975) < 0.025 OR
              (V > 0.95 AND V < 1.72 AND (U < 0.05 OR U > 0.77))
      *        The frame round the glass: brushed aluminium.
               MOVE 0.6 TO ALBEDO-R ALBEDO-G
               MOVE 0.62 TO ALBEDO-B
               MOVE 1 TO METALNESS
               MOVE 0.35 TO ROUGHNESS
           END-IF
           IF V > 0.3 AND V < 0.36 AND U > 0.31 AND U < 0.51
               MOVE 0.65 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 1 TO METALNESS
               MOVE 0.22 TO ROUGHNESS
           END-IF
           IF FUNCTION ABS(U - 0.41) < 0.002 AND V < 0.48
               MOVE 0.1 TO ALBEDO-R ALBEDO-G ALBEDO-B
           END-IF.

      * The lamp inside: brightest at the top of the window, warm.
       LIGHT-THE-INSIDE.
           COMPUTE DY = FUNCTION MAX(0, 1 - (1.7 - V) / 0.9)
           COMPUTE SHADE-R = SHADE-R + ALBEDO-R * INSIDE-LAMP
                           * (0.25 + DY)
           COMPUTE SHADE-G = SHADE-G + ALBEDO-G * INSIDE-LAMP
                           * (0.24 + DY * 0.95)
           COMPUTE SHADE-B = SHADE-B + ALBEDO-B * INSIDE-LAMP
                           * (0.22 + DY * 0.85).

      * Glass: what is behind it shows through, and the tubes in the
      * ceiling shine in it.
       LOOK-THROUGH-THE-GLASS.
           COMPUTE BEHIND-R = SHADE-R * 0.85
           COMPUTE BEHIND-G = SHADE-G * 0.87
           COMPUTE BEHIND-B = SHADE-B * 0.9
           MOVE 0 TO ALBEDO-R ALBEDO-G ALBEDO-B METALNESS
           MOVE 0 TO GLOW-R GLOW-G GLOW-B
           MOVE 0.04 TO ROUGHNESS
           MOVE 1 TO OCCLUSION
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           PERFORM LIGHT-THE-SURFACE
           COMPUTE SHADE-R = SHADE-R + BEHIND-R
           COMPUTE SHADE-G = SHADE-G + BEHIND-G
           COMPUTE SHADE-B = SHADE-B + BEHIND-B.

       COPY ROOMLIGHT.
