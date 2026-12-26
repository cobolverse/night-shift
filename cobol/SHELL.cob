       IDENTIFICATION DIVISION.
       PROGRAM-ID. SHELL.
      * The room itself: the ceiling and its lights, and four walls.
      * GRAIN-W says which: 1 the ceiling, 2 the north wall with the
      * bank's name and the clock, 3 the south wall with the windows,
      * 4 the east wall with the door, 5 the west wall, where the
      * tapes are kept.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       01 BANK-NAME                PIC X(44) VALUE
          "NIGHT SHIFT SAVINGS AND LOAN  DATA CENTER".
       01 EXIT-WORD                PIC X(4) VALUE "EXIT".
      * Three in the morning, when the page starts.
       01 STARTED-AT-HOURS         COMP-1 VALUE 2.9.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 WHICH                    PIC S9(9) COMP-5.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 DX                       COMP-1.
       01 DY                       COMP-1.
       01 DIST                     COMP-1.
       01 LUCK                     COMP-1.
       01 CELL-U                   COMP-1.
       01 CELL-V                   COMP-1.
       01 HOURS                    COMP-1.
       01 HAND-ANGLE               COMP-1.
       01 HAND-LENGTH              COMP-1.
       01 HAND-WIDTH               COMP-1.
       01 ALONG                    COMP-1.
       01 ASIDE                    COMP-1.
       01 LOOK.
          05 LOOK-X                COMP-1.
          05 LOOK-Y                COMP-1.
          05 LOOK-Z                COMP-1.
       01 BEARING                  COMP-1.
       01 RISE                     COMP-1.
       01 TOWER                    COMP-1.
       01 TOWER-NO                 COMP-1.
       01 SHELF                    COMP-1.
       01 SLOT-NO                  COMP-1.
       01 LETTER.
          05 LETTER-X              COMP-1.
          05 LETTER-Y              COMP-1.
       01 INK                      COMP-1.
       01 IN-WINDOW                PIC S9(4) COMP-5.
       01 LENGTH-OF                COMP-1.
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
           COMPUTE WHICH = GRAIN-W + 0.5
           MOVE TEX-U TO U
           MOVE TEX-V TO V
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B IN-WINDOW
           MOVE 1 TO OCCLUSION
      *    Pale green-grey paint, a black skirting at the floor.
           MOVE 0.36 TO ALBEDO-R
           MOVE 0.39 TO ALBEDO-G
           MOVE 0.35 TO ALBEDO-B
           MOVE 0.8 TO ROUGHNESS
           EVALUATE WHICH
               WHEN 1 PERFORM DRESS-THE-CEILING
               WHEN 2 PERFORM DRESS-THE-NORTH-WALL
               WHEN 3 PERFORM DRESS-THE-SOUTH-WALL
               WHEN 4 PERFORM DRESS-THE-EAST-WALL
               WHEN OTHER PERFORM DRESS-THE-WEST-WALL
           END-EVALUATE
           IF WHICH > 1 AND V < 0.1
               MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.5 TO ROUGHNESS
           END-IF
           IF WHICH > 1
               COMPUTE OCCLUSION = OCCLUSION * (0.55 + 0.45
                   * FUNCTION MIN(1, V * 2))
           END-IF
           PERFORM LIGHT-THE-SURFACE
           IF IN-WINDOW = 1
               PERFORM LOOK-OUT-OF-THE-WINDOW
           END-IF
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * Acoustic tiles in a white grid, and the light fixtures: a
      * fixture that is on is a bright panel; one that is off, grey.
       DRESS-THE-CEILING.
           MOVE 0.46 TO ALBEDO-R ALBEDO-G
           MOVE 0.44 TO ALBEDO-B
           MOVE 0.95 TO ROUGHNESS
           COMPUTE CELL-U = FUNCTION INTEGER(U * 160)
           COMPUTE CELL-V = FUNCTION INTEGER(V * 160)
           COMPUTE LUCK = FUNCTION MOD(CELL-U * 1103
                          + CELL-V * 2269 + 37, 4093)
           COMPUTE LUCK = FUNCTION MOD(LUCK * LUCK
                          + CELL-U * 17, 4093) / 4093
           IF LUCK < 0.25
               MOVE 0.25 TO ALBEDO-R ALBEDO-G ALBEDO-B
           END-IF
           IF FUNCTION MOD(U, 0.6) < 0.018 OR FUNCTION MOD(V, 0.6)
              < 0.018
               MOVE 0.6 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.5 TO ROUGHNESS
               MOVE 0.4 TO METALNESS
           END-IF
           COMPUTE TUBE-I = FUNCTION INTEGER(U / TUBE-PITCH-X)
           COMPUTE TUBE-J = FUNCTION INTEGER(V / TUBE-PITCH-Z)
           PERFORM FIND-THE-TUBE
           COMPUTE DX = FUNCTION ABS(U - TUBE-X)
           COMPUTE DY = FUNCTION ABS(V - TUBE-Z)
           IF DX < TUBE-LENGTH / 2 + 0.06 AND DY < 0.2
               IF DX < TUBE-LENGTH / 2 AND DY < 0.16
                   MOVE 0.55 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.3 TO ROUGHNESS
      *            A prismatic diffuser, brighter over each tube.
                   COMPUTE TUBE-GLOW = TUBE-ON * (2.6 + 1.1
                       * FUNCTION COS(DY / 0.16 * 3.1416 * 2) ** 2)
                       * (0.92 + 0.08 * FUNCTION SIN(U * 900)
                       * FUNCTION SIN(V * 900))
                   COMPUTE GLOW-R = TUBE-GLOW * TUBE-WARM-R
                   COMPUTE GLOW-G = TUBE-GLOW * TUBE-WARM-G
                   COMPUTE GLOW-B = TUBE-GLOW * TUBE-WARM-B
               ELSE
                   MOVE 0.7 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 1 TO METALNESS
                   MOVE 0.35 TO ROUGHNESS
               END-IF
           END-IF.

      * The bank's name in painted letters, and a clock that keeps
      * the night's time, its second hand sweeping.
       DRESS-THE-NORTH-WALL.
           COMPUTE LETTER-X = (U - HALL-W / 2) / 0.13 + 22
           COMPUTE LETTER-Y = (V - 2.32) / 0.17
           IF LETTER-X > 0 AND LETTER-X < 44 AND LETTER-Y > 0
              AND LETTER-Y < 1
               CALL "DRAW-TEXT" USING BANK-NAME LETTER INK
               IF INK = 1
                   MOVE 0.03 TO ALBEDO-R
                   MOVE 0.06 TO ALBEDO-G
                   MOVE 0.16 TO ALBEDO-B
                   MOVE 0.4 TO ROUGHNESS
               END-IF
           END-IF
           COMPUTE DX = U - HALL-W * 0.5
           COMPUTE DY = V - 1.85
           COMPUTE DIST = FUNCTION SQRT(DX * DX + DY * DY)
           IF DIST < 0.2
               PERFORM DRESS-THE-CLOCK
           END-IF.

       DRESS-THE-CLOCK.
           IF DIST > 0.18
               MOVE 0.05 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 1 TO METALNESS
               MOVE 0.3 TO ROUGHNESS
           ELSE
               MOVE 0.72 TO ALBEDO-R ALBEDO-G
               MOVE 0.68 TO ALBEDO-B
               MOVE 0.35 TO ROUGHNESS
               COMPUTE HAND-ANGLE = FUNCTION ATAN(DX / (DY + 0.00001))
               IF DY < 0
                   COMPUTE HAND-ANGLE = HAND-ANGLE + FUNCTION PI
               END-IF
      *        The marks for the hours.
               IF DIST > 0.15 AND DIST < 0.17
                  AND FUNCTION ABS(FUNCTION MOD(HAND-ANGLE
                  / (FUNCTION PI / 6) + 12.5, 1) - 0.5) < 0.06
                   MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
               END-IF
               COMPUTE HOURS = STARTED-AT-HOURS + CLOCK / 3600
               COMPUTE HAND-ANGLE = FUNCTION MOD(HOURS, 12) / 12
                                  * 2 * FUNCTION PI
               MOVE 0.09 TO HAND-LENGTH
               MOVE 0.007 TO HAND-WIDTH
               PERFORM DRAW-A-HAND
               COMPUTE HAND-ANGLE = FUNCTION MOD(HOURS, 1)
                                  * 2 * FUNCTION PI
               MOVE 0.14 TO HAND-LENGTH
               MOVE 0.005 TO HAND-WIDTH
               PERFORM DRAW-A-HAND
               COMPUTE HAND-ANGLE = FUNCTION MOD(CLOCK, 60) / 60
                                  * 2 * FUNCTION PI
               MOVE 0.15 TO HAND-LENGTH
               MOVE 0.0018 TO HAND-WIDTH
               PERFORM DRAW-A-HAND
               IF HAND-WIDTH < 0
                   MOVE 0.5 TO ALBEDO-R
                   MOVE 0.02 TO ALBEDO-G ALBEDO-B
               END-IF
           END-IF.

      * A hand, clockwise from twelve. A hand that covers this spot
      * blackens it; the second hand marks itself red by turning
      * HAND-WIDTH below zero.
       DRAW-A-HAND.
           COMPUTE ALONG = DX * FUNCTION SIN(HAND-ANGLE)
                         + DY * FUNCTION COS(HAND-ANGLE)
           COMPUTE ASIDE = DX * FUNCTION COS(HAND-ANGLE)
                         - DY * FUNCTION SIN(HAND-ANGLE)
           IF ALONG > -0.02 AND ALONG < HAND-LENGTH
              AND FUNCTION ABS(ASIDE) < HAND-WIDTH
               MOVE 0.015 TO ALBEDO-R ALBEDO-G ALBEDO-B
               IF HAND-WIDTH < 0.002
                   MOVE -1 TO HAND-WIDTH
               END-IF
           END-IF.

      * Windows, floor to nearly the ceiling, in aluminium frames.
       DRESS-THE-SOUTH-WALL.
           IF V > 0.85 AND V < 2.55 AND U > 0.3 AND U < HALL-W - 0.3
               IF FUNCTION MOD(U - 0.3, 1.5) < 0.06 OR V < 0.89
                  OR V > 2.51
                   MOVE 0.5 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 1 TO METALNESS
                   MOVE 0.4 TO ROUGHNESS
               ELSE
                   MOVE 1 TO IN-WINDOW
                   MOVE 0 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.03 TO ROUGHNESS
               END-IF
           END-IF.

      * The city at three in the morning: towers, a few windows lit,
      * a red lamp on top of the tallest, and the sky above.
       LOOK-OUT-OF-THE-WINDOW.
           COMPUTE LOOK-X = SPOT-X - EYE-X
           COMPUTE LOOK-Y = SPOT-Y - EYE-Y
           COMPUTE LOOK-Z = SPOT-Z - EYE-Z
           COMPUTE LENGTH-OF = FUNCTION SQRT(LOOK-X ** 2 + LOOK-Y ** 2
                                             + LOOK-Z ** 2) + 0.0001
           COMPUTE BEARING = LOOK-X / LENGTH-OF * 1.2
           COMPUTE RISE = LOOK-Y / LENGTH-OF + 0.08
           COMPUTE TOWER-NO = FUNCTION INTEGER(BEARING * 14 + 40)
           COMPUTE LUCK = FUNCTION MOD(TOWER-NO * 1103
                          + 7 * 2269 + 37, 4093)
           COMPUTE LUCK = FUNCTION MOD(LUCK * LUCK
                          + TOWER-NO * 17, 4093) / 4093
           COMPUTE TOWER = 0.02 + 0.2 * LUCK * LUCK
           IF RISE < TOWER
      *        A tower: dark, its windows in a grid, some of them lit.
               COMPUTE CELL-U = FUNCTION INTEGER(BEARING * 70)
               COMPUTE CELL-V = FUNCTION INTEGER(RISE * 90)
               COMPUTE LUCK = FUNCTION MOD(CELL-U * 1103
                              + CELL-V * 2269 + 37, 4093)
               COMPUTE LUCK = FUNCTION MOD(LUCK * LUCK
                              + CELL-U * 17, 4093) / 4093
               COMPUTE IN-R = 0.006 + 0.004 * TOWER
               COMPUTE IN-G = 0.007 + 0.004 * TOWER
               COMPUTE IN-B = 0.012 + 0.006 * TOWER
               IF LUCK < 0.15 AND FUNCTION MOD(BEARING * 70, 1) < 0.55
                  AND FUNCTION MOD(RISE * 90, 1) < 0.45
                   COMPUTE IN-R = 0.7 + LUCK * 4
                   COMPUTE IN-G = 0.5 + LUCK * 3
                   COMPUTE IN-B = 0.22 + LUCK * 4
               END-IF
               IF TOWER > 0.17 AND RISE > TOWER - 0.003
                  AND FUNCTION MOD(BEARING * 14 + 40, 1) > 0.45
                  AND FUNCTION MOD(BEARING * 14 + 40, 1) < 0.55
                  AND FUNCTION MOD(CLOCK, 1.7) < 0.4
                   MOVE 1.6 TO IN-R
                   MOVE 0.06 TO IN-G IN-B
               END-IF
           ELSE
      *        The sky: dark blue overhead, and over the city the
      *        orange of its street lamps.
               COMPUTE IN-R = 0.012 + 0.11 * FUNCTION EXP(0 - RISE * 9)
               COMPUTE IN-G = 0.016 + 0.06 * FUNCTION EXP(0 - RISE * 9)
               COMPUTE IN-B = 0.05 + 0.03 * FUNCTION EXP(0 - RISE * 6)
           END-IF
           COMPUTE SHADE-R = SHADE-R + IN-R
           COMPUTE SHADE-G = SHADE-G + IN-G
           COMPUTE SHADE-B = SHADE-B + IN-B.

      * The door out, and the sign over it.
       DRESS-THE-EAST-WALL.
           COMPUTE DX = U - HALL-D / 2
           IF FUNCTION ABS(DX) < 0.5 AND V < 2.12
               MOVE 0.16 TO ALBEDO-R ALBEDO-G
               MOVE 0.17 TO ALBEDO-B
               MOVE 0.45 TO ROUGHNESS
               MOVE 0.4 TO METALNESS
               IF FUNCTION ABS(DX) > 0.46 OR V > 2.08
                   MOVE 0.05 TO ALBEDO-R ALBEDO-G ALBEDO-B
               END-IF
               IF V > 0.95 AND V < 1.02 AND FUNCTION ABS(DX) < 0.4
                   MOVE 0.7 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 1 TO METALNESS
                   MOVE 0.25 TO ROUGHNESS
               END-IF
           END-IF
           IF FUNCTION ABS(DX) < 0.22 AND V > 2.3 AND V < 2.52
               MOVE 0.1 TO ALBEDO-R ALBEDO-G ALBEDO-B
               COMPUTE LETTER-X = (DX + 0.17) / 0.085
               COMPUTE LETTER-Y = (V - 2.34) / 0.14
               IF LETTER-X > 0 AND LETTER-X < 4 AND LETTER-Y > 0
                  AND LETTER-Y < 1
                   CALL "DRAW-TEXT" USING EXIT-WORD LETTER INK
                   IF INK = 1
                       MOVE 0.6 TO GLOW-R
                       MOVE 6 TO GLOW-G
                       MOVE 1.5 TO GLOW-B
                   END-IF
               END-IF
           END-IF.

      * The tape library: shelves of reels, each with a coloured ring
      * to say how long it must be kept, and a white label.
       DRESS-THE-WEST-WALL.
           IF V > 0.12 AND V < 2.28 AND U > 0.6 AND U < HALL-D - 0.6
               COMPUTE SHELF = FUNCTION MOD(V - 0.12, 0.36)
               COMPUTE SLOT-NO = FUNCTION INTEGER((U - 0.6) / 0.032)
               COMPUTE CELL-V = FUNCTION INTEGER((V - 0.12) / 0.36)
               COMPUTE LUCK = FUNCTION MOD(SLOT-NO * 1103
                              + CELL-V * 2269 + 37, 4093)
               COMPUTE LUCK = FUNCTION MOD(LUCK * LUCK
                              + SLOT-NO * 17, 4093) / 4093
               IF SHELF < 0.025
                   MOVE 0.45 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.7 TO METALNESS
                   MOVE 0.45 TO ROUGHNESS
               ELSE
                   IF SHELF < 0.3 AND LUCK > 0.08
      *                A reel seen edge on, in its canister.
                       MOVE 0.04 TO ALBEDO-R ALBEDO-G
                       MOVE 0.05 TO ALBEDO-B
                       MOVE 0.4 TO ROUGHNESS
                       IF FUNCTION MOD(U - 0.6, 0.032) < 0.004
                           MOVE 0.01 TO ALBEDO-R ALBEDO-G ALBEDO-B
                       END-IF
                       IF SHELF > 0.2 AND SHELF < 0.24
                           EVALUATE TRUE
                               WHEN LUCK < 0.35
                                   MOVE 0.05 TO ALBEDO-R
                                   MOVE 0.15 TO ALBEDO-G
                                   MOVE 0.45 TO ALBEDO-B
                               WHEN LUCK < 0.6
                                   MOVE 0.5 TO ALBEDO-R
                                   MOVE 0.06 TO ALBEDO-G ALBEDO-B
                               WHEN LUCK < 0.8
                                   MOVE 0.55 TO ALBEDO-R ALBEDO-G
                                   MOVE 0.08 TO ALBEDO-B
                               WHEN OTHER
                                   MOVE 0.6 TO ALBEDO-R ALBEDO-G
                                   MOVE 0.6 TO ALBEDO-B
                           END-EVALUATE
                       END-IF
                       IF SHELF > 0.1 AND SHELF < 0.16
                          AND FUNCTION MOD(U - 0.6, 0.032) > 0.008
                          AND FUNCTION MOD(U - 0.6, 0.032) < 0.026
                           MOVE 0.62 TO ALBEDO-R ALBEDO-G
                           MOVE 0.58 TO ALBEDO-B
                       END-IF
                   ELSE
                       MOVE 0.03 TO ALBEDO-R ALBEDO-G ALBEDO-B
                       MOVE 0.3 TO OCCLUSION
                   END-IF
               END-IF
           END-IF.

       COPY ROOMLIGHT.
