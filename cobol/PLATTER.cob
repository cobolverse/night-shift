       IDENTIFICATION DIVISION.
       PROGRAM-ID. PLATTER.
      * The smoked lid of a disk drive, and the pack spinning under
      * it: a stack of platters at 2,400 turns a minute, their
      * brushed surface throwing a streak of light that stays still
      * while the disk turns beneath it, and the access arm, which
      * moves in and out when the job reads or posts an account.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 TAG                      PIC S9(9) COMP-5.
       01 DISK-NO                  PIC S9(9) COMP-5.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 DX                       COMP-1.
       01 DY                       COMP-1.
       01 RADIUS                   COMP-1.
       01 ARM-AT                   COMP-1.
       01 BRUSH                    COMP-1.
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
           COMPUTE DISK-NO = TAG / 16
           MOVE TEX-U TO U
           MOVE TEX-V TO V
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B
           MOVE 1 TO OCCLUSION
           MOVE 0.03 TO ALBEDO-R ALBEDO-G ALBEDO-B
           MOVE 0.5 TO ROUGHNESS
           IF SN-Y > 0.7
               PERFORM DRESS-THE-PACK
           ELSE
      *        The sides of the lid: the stack seen edge on.
               IF FUNCTION MOD(V, 0.022) < 0.004 AND V > 0.02
                  AND V < 0.13
                   MOVE 0.6 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 1 TO METALNESS
                   MOVE 0.3 TO ROUGHNESS
               END-IF
           END-IF
           PERFORM LIGHT-THE-SURFACE
           PERFORM SMOKE-THE-LID
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * The top platter, seen from above, round the spindle.
       DRESS-THE-PACK.
           COMPUTE DX = U - 0.3
           COMPUTE DY = V - 0.29
           COMPUTE RADIUS = FUNCTION SQRT(DX * DX + DY * DY)
           IF RADIUS < 0.25
               MOVE 0.75 TO ALBEDO-R ALBEDO-G
               MOVE 0.77 TO ALBEDO-B
               MOVE 1 TO METALNESS
      *        Brushed round and round, so its shine is a streak
      *        across the disk, not a spot.
               COMPUTE BRUSH = FUNCTION SIN(RADIUS * 2400)
               COMPUTE ROUGHNESS = 0.18 + 0.04 * BRUSH
               COMPUTE SN-X = SN-X + DY / RADIUS * 0.07
               COMPUTE SN-Z = SN-Z - DX / RADIUS * 0.07
               IF RADIUS < 0.055
                   MOVE 0.2 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.35 TO ROUGHNESS
               END-IF
               IF RADIUS < 0.03
                   MOVE 0.6 TO ALBEDO-R
                   MOVE 0.08 TO ALBEDO-G ALBEDO-B
                   MOVE 0 TO METALNESS
               END-IF
           END-IF
      *    The arm comes in from the back right, over the platter.
           COMPUTE ARM-AT = 0.56 - DISK-ARM(DISK-NO) * 0.2
           IF U > 0.44 AND U < ARM-AT + 0.04 AND FUNCTION ABS(V
              - 0.46) < 0.018
               MOVE 0.3 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 1 TO METALNESS
               MOVE 0.4 TO ROUGHNESS
           END-IF
           COMPUTE LENGTH-OF = FUNCTION SQRT(SN-X ** 2 + SN-Y ** 2
                                             + SN-Z ** 2)
           COMPUTE SN-X = SN-X / LENGTH-OF
           COMPUTE SN-Y = SN-Y / LENGTH-OF
           COMPUTE SN-Z = SN-Z / LENGTH-OF.

      * Smoked brown plastic over it all: most of the light is kept
      * out, and the lid shines on top.
       SMOKE-THE-LID.
           COMPUTE BEHIND-R = SHADE-R * 0.42
           COMPUTE BEHIND-G = SHADE-G * 0.3
           COMPUTE BEHIND-B = SHADE-B * 0.22
           MOVE 0 TO ALBEDO-R ALBEDO-G ALBEDO-B METALNESS
           MOVE 0.06 TO ROUGHNESS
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
