       IDENTIFICATION DIVISION.
       PROGRAM-ID. BRIGHT.
      * The first step of the glow: the room at a quarter of its
      * size, keeping only the light brighter than the paint can be,
      * which is the lamps, the tubes, the screens and the city.
      * Sixteen pixels of the room go into each of these.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 THRESHOLD                COMP-1 VALUE 1.4.
          88 THRESHOLD-RANGE       VALUE 0 THRU 4.
       01 KNEE                     COMP-1 VALUE 0.7.
       78 SHRUNK-BY                VALUE 4.
       LOCAL-STORAGE SECTION.
       01 COL-NO                   PIC S9(9) COMP-5.
       01 ROW-NO                   PIC S9(9) COMP-5.
       01 STEP-X                   PIC S9(9) COMP-5.
       01 STEP-Y                   PIC S9(9) COMP-5.
       01 SUM-R                    COMP-1.
       01 SUM-G                    COMP-1.
       01 SUM-B                    COMP-1.
       01 LEVEL                    COMP-1.
       01 KEEP                     COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W              COMP-1.
          05 SCREEN-H              COMP-1.
       01 ROOM.
          05 ROOM-ROW OCCURS 4096 TIMES.
             10 ROOM-DOT OCCURS 4096 TIMES.
                15 ROOM-R          COMP-1.
                15 ROOM-G          COMP-1.
                15 ROOM-B          COMP-1.
       01 PIXEL.
          05 PIXEL-X               COMP-1.
          05 PIXEL-Y               COMP-1.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING FRAME ROOM PIXEL COLOR-OUT.
       MAIN-LINE.
           MOVE 0 TO SUM-R SUM-G SUM-B
           COMPUTE COL-NO = FUNCTION INTEGER(PIXEL-X) * SHRUNK-BY + 1
           COMPUTE ROW-NO = FUNCTION INTEGER(PIXEL-Y) * SHRUNK-BY + 1
           PERFORM VARYING STEP-Y FROM 0 BY 1 UNTIL STEP-Y > 3
               PERFORM VARYING STEP-X FROM 0 BY 1 UNTIL STEP-X > 3
                   ADD ROOM-R(ROW-NO + STEP-Y, COL-NO + STEP-X)
                       TO SUM-R
                   ADD ROOM-G(ROW-NO + STEP-Y, COL-NO + STEP-X)
                       TO SUM-G
                   ADD ROOM-B(ROW-NO + STEP-Y, COL-NO + STEP-X)
                       TO SUM-B
               END-PERFORM
           END-PERFORM
           COMPUTE SUM-R = SUM-R / 16
           COMPUTE SUM-G = SUM-G / 16
           COMPUTE SUM-B = SUM-B / 16
      *    A soft knee, so that the glow fades in, not on.
           COMPUTE LEVEL = FUNCTION MAX(SUM-R, FUNCTION MAX(SUM-G,
                           SUM-B)) + 0.0001
           COMPUTE KEEP = FUNCTION MAX(0, LEVEL - THRESHOLD + KNEE)
           COMPUTE KEEP = FUNCTION MIN(KEEP, 2 * KNEE)
           COMPUTE KEEP = KEEP * KEEP / (4 * KNEE)
           COMPUTE KEEP = FUNCTION MAX(KEEP, LEVEL - THRESHOLD) / LEVEL
           COMPUTE OUT-R = SUM-R * KEEP
           COMPUTE OUT-G = SUM-G * KEEP
           COMPUTE OUT-B = SUM-B * KEEP
           GOBACK.
