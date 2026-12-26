       IDENTIFICATION DIVISION.
       PROGRAM-ID. FASCIA.
      * The fronts of the smaller machines: a disk drive, the line
      * printer and the card reader. Each has a strip of controls
      * near the top, with its name and its lamps, and a door
      * below. The kind of machine comes in GRAIN-W, with its
      * number, and its lamps follow the job.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       01 PRINTER-NAME             PIC X(12) VALUE "LINE PRINTER".
       01 READER-NAME              PIC X(11) VALUE "CARD READER".
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 TAG                      PIC S9(9) COMP-5.
       01 KIND                     PIC S9(9) COMP-5.
       01 UNIT-NO                  PIC S9(9) COMP-5.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 TOP-OF                   COMP-1.
       01 DX                       COMP-1.
       01 BUSY                     COMP-1.
       01 LETTER.
          05 LETTER-X              COMP-1.
          05 LETTER-Y              COMP-1.
       01 INK                      COMP-1.
       01 LENGTH-OF                COMP-1.
       01 DISK-NAME.
          05 FILLER                PIC X(6) VALUE "DISK 2".
          05 DISK-UNIT             PIC 9.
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
           COMPUTE KIND = FUNCTION MOD(TAG, 16)
           COMPUTE UNIT-NO = TAG / 16
           COMPUTE DISK-UNIT = FUNCTION MOD(UNIT-NO - 1, 10)
           MOVE TEX-U TO U
           MOVE TEX-V TO V
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B
           MOVE 1 TO OCCLUSION
           MOVE 0.36 TO ROUGHNESS
           EVALUATE KIND
               WHEN 3 MOVE 0.48 TO ALBEDO-R
                      MOVE 0.13 TO ALBEDO-G
                      MOVE 0.03 TO ALBEDO-B
                      MOVE 0.86 TO TOP-OF
                      MOVE DISK-BUSY(UNIT-NO) TO BUSY
               WHEN 4 MOVE 0.62 TO ALBEDO-R
                      MOVE 0.58 TO ALBEDO-G
                      MOVE 0.48 TO ALBEDO-B
                      MOVE 1.06 TO TOP-OF
                      MOVE JOB-BUSY TO BUSY
               WHEN OTHER
                      MOVE 0.03 TO ALBEDO-R
                      MOVE 0.08 TO ALBEDO-G
                      MOVE 0.22 TO ALBEDO-B
                      MOVE 1.0 TO TOP-OF
                      MOVE READER-BUSY TO BUSY
           END-EVALUATE
           EVALUATE TRUE
               WHEN V > TOP-OF - 0.17 AND V < TOP-OF - 0.04
                    AND U > 0.04 AND U < 0.76
                   PERFORM DRESS-THE-CONTROLS
               WHEN V < 0.07
                   MOVE 0.015 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.7 TO ROUGHNESS
               WHEN KIND = 4 AND V > 0.36 AND V < 0.76
                    AND U > 0.08 AND U < 0.78
                   PERFORM DRESS-THE-PRINTER-WINDOW
               WHEN OTHER
                   IF FUNCTION ABS(V - (TOP-OF - 0.2)) < 0.002
                      OR FUNCTION ABS(U - 0.4) < 0.002
                       COMPUTE ALBEDO-R = ALBEDO-R * 0.2
                       COMPUTE ALBEDO-G = ALBEDO-G * 0.2
                       COMPUTE ALBEDO-B = ALBEDO-B * 0.2
                   END-IF
           END-EVALUATE
           PERFORM LIGHT-THE-SURFACE
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * A black strip: the machine's name in white, then its lamps:
      * READY, always on at night, and SELECT, when it is working.
       DRESS-THE-CONTROLS.
           MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
           MOVE 0.3 TO ROUGHNESS
           COMPUTE LETTER-X = (U - 0.07) / 0.026
           COMPUTE LETTER-Y = (V - TOP-OF + 0.135) / 0.035
           IF LETTER-Y > 0 AND LETTER-Y < 1 AND LETTER-X > 0
               EVALUATE KIND
                   WHEN 3
                       IF LETTER-X < 7
                           CALL "DRAW-TEXT" USING DISK-NAME LETTER INK
                       END-IF
                   WHEN 4
                       IF LETTER-X < 12
                           CALL "DRAW-TEXT" USING PRINTER-NAME
                                LETTER INK
                       END-IF
                   WHEN OTHER
                       IF LETTER-X < 11
                           CALL "DRAW-TEXT" USING READER-NAME
                                LETTER INK
                       END-IF
               END-EVALUATE
               IF INK = 1
                   MOVE 0.7 TO ALBEDO-R ALBEDO-G ALBEDO-B
               END-IF
           END-IF
           IF V > TOP-OF - 0.09 AND V < TOP-OF - 0.06
              AND U > 0.5 AND U < 0.72
               COMPUTE DX = FUNCTION MOD(U - 0.5, 0.075)
               IF DX < 0.05
                   MOVE 0.5 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.15 TO ROUGHNESS
                   EVALUATE TRUE
                       WHEN U < 0.575
                           MOVE 2.2 TO GLOW-R GLOW-G
                           MOVE 1.8 TO GLOW-B
                       WHEN U < 0.65
                           COMPUTE GLOW-R = 2.6 * BUSY
                           COMPUTE GLOW-G = 2.0 * BUSY
                           COMPUTE GLOW-B = 0.6 * BUSY
                       WHEN OTHER
                           COMPUTE GLOW-R = 2.4 * ALARM
                           COMPUTE GLOW-G = 0.2 * ALARM
                           COMPUTE GLOW-B = 0.1 * ALARM
                   END-EVALUATE
               END-IF
           END-IF.

      * The printer's window: behind it the print chain, a band of
      * type racing past the hammers.
       DRESS-THE-PRINTER-WINDOW.
           MOVE 0.04 TO ALBEDO-R ALBEDO-G ALBEDO-B
           MOVE 0.08 TO ROUGHNESS
           IF V > 0.52 AND V < 0.6
               COMPUTE DX = FUNCTION MOD(U * 60 + CLOCK * 30 * BUSY, 1)
               MOVE 0.55 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 1 TO METALNESS
               COMPUTE ROUGHNESS = 0.2 + 0.3 * DX
           END-IF
           IF FUNCTION ABS(U - 0.08) < 0.01 OR FUNCTION ABS(U - 0.78)
              < 0.01 OR FUNCTION ABS(V - 0.36) < 0.01
              OR FUNCTION ABS(V - 0.76) < 0.01
               MOVE 0.5 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 1 TO METALNESS
               MOVE 0.3 TO ROUGHNESS
           END-IF.

       COPY ROOMLIGHT.
