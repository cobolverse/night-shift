       IDENTIFICATION DIVISION.
       PROGRAM-ID. BUILD.
      * Lays the machine room out from its floor plan, the copybook
      * ROOM. It reads the plan a square at a time and puts down the
      * boxes each machine is made of: where each one stands, how
      * big it is, which way it faces, and which COBOL material
      * paints each of its faces. The page turns boxes into
      * triangles; everything about the room is decided here.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ROOM.
       78 CELL                     VALUE 0.9.
       78 CEILING-HEIGHT           VALUE 3.1.
      * The materials, one COBOL program each.
       78 STEEL                    VALUE 1.
       78 TAPE                     VALUE 2.
       78 PANEL                    VALUE 3.
       78 PLATTER                  VALUE 4.
       78 FASCIA                   VALUE 5.
       78 PAPER                    VALUE 6.
       78 GLASS-SCREEN             VALUE 7.
       78 KEYS                     VALUE 8.
      * The kinds of machine, which decide the paint.
       78 TAPE-DRIVE               VALUE 1.
       78 PROCESSOR                VALUE 2.
       78 DISK-DRIVE               VALUE 3.
       78 LINE-PRINTER             VALUE 4.
       78 DESK                     VALUE 5.
       78 READER                   VALUE 6.
       01 ROW-NO                   PIC S9(4) COMP-5.
       01 COL-NO                   PIC S9(4) COMP-5.
       01 SQUARE                   PIC X.
       01 KIND-NOW                 PIC S9(4) COMP-5.
       01 FACES                    PIC S9(4) COMP-5.
       01 MIDDLE-X                 COMP-2.
       01 MIDDLE-Z                 COMP-2.
      * A box about to be put down: across, up and deep are as the
      * machine sees them; BACK is how far its middle is set back
      * from the middle of the square, toward the wall behind it.
       01 NEXT-BOX.
          05 NB-ACROSS             COMP-2.
          05 NB-UP                 COMP-2.
          05 NB-DEEP               COMP-2.
          05 NB-BACK               COMP-2.
          05 NB-LIFT               COMP-2.
          05 NB-FRONT              PIC S9(4) COMP-5.
          05 NB-TOP                PIC S9(4) COMP-5.
          05 NB-SIDES              PIC S9(4) COMP-5.
       LINKAGE SECTION.
       01 BOXES.
          05 BOX-COUNT             PIC S9(4) COMP-5.
          05 BOX OCCURS 600 TIMES.
             10 BOX-X              COMP-2.
             10 BOX-Y              COMP-2.
             10 BOX-Z              COMP-2.
             10 BOX-W              COMP-2.
             10 BOX-H              COMP-2.
             10 BOX-D              COMP-2.
             10 BOX-FACING         PIC S9(4) COMP-5.
                88 FACES-SOUTH     VALUE 1.
                88 FACES-NORTH     VALUE 2.
             10 BOX-FRONT          PIC S9(4) COMP-5.
             10 BOX-TOP            PIC S9(4) COMP-5.
             10 BOX-SIDES          PIC S9(4) COMP-5.
             10 BOX-KIND           PIC S9(4) COMP-5.
             10 BOX-MACHINE        PIC S9(4) COMP-5.
       01 THE-ROOM.
          05 ROOM-WIDTH            COMP-2.
          05 ROOM-DEPTH            COMP-2.
          05 ROOM-HEIGHT           COMP-2.
          05 MACHINES-OF OCCURS 6 TIMES PIC S9(4) COMP-5.
       PROCEDURE DIVISION USING BOXES THE-ROOM.
       MAIN-LINE.
           MOVE 0 TO BOX-COUNT
           INITIALIZE THE-ROOM
           COMPUTE ROOM-WIDTH = PLAN-COLUMNS * CELL
           COMPUTE ROOM-DEPTH = PLAN-ROWS * CELL
           MOVE CEILING-HEIGHT TO ROOM-HEIGHT
           PERFORM VARYING ROW-NO FROM 1 BY 1 UNTIL ROW-NO > PLAN-ROWS
               PERFORM VARYING COL-NO FROM 1 BY 1
                       UNTIL COL-NO > PLAN-COLUMNS
                   MOVE PLAN-ROW(ROW-NO)(COL-NO:1) TO SQUARE
                   PERFORM READ-THE-SQUARE
               END-PERFORM
           END-PERFORM
           GOBACK.

      * Which machine stands here, if any, and which way it faces.
       READ-THE-SQUARE.
           MOVE 0 TO KIND-NOW
           MOVE 1 TO FACES
           EVALUATE SQUARE
               WHEN "T" MOVE TAPE-DRIVE TO KIND-NOW
               WHEN "t" MOVE TAPE-DRIVE TO KIND-NOW
                        MOVE 2 TO FACES
               WHEN "C" MOVE PROCESSOR TO KIND-NOW
               WHEN "c" MOVE PROCESSOR TO KIND-NOW
                        MOVE 2 TO FACES
               WHEN "D" MOVE DISK-DRIVE TO KIND-NOW
               WHEN "d" MOVE DISK-DRIVE TO KIND-NOW
                        MOVE 2 TO FACES
               WHEN "P" MOVE LINE-PRINTER TO KIND-NOW
               WHEN "p" MOVE LINE-PRINTER TO KIND-NOW
                        MOVE 2 TO FACES
               WHEN "K" MOVE DESK TO KIND-NOW
               WHEN "k" MOVE DESK TO KIND-NOW
                        MOVE 2 TO FACES
               WHEN "R" MOVE READER TO KIND-NOW
               WHEN "r" MOVE READER TO KIND-NOW
                        MOVE 2 TO FACES
           END-EVALUATE
           IF KIND-NOW > 0
               ADD 1 TO MACHINES-OF(KIND-NOW)
               COMPUTE MIDDLE-X = (COL-NO - 0.5) * CELL
               COMPUTE MIDDLE-Z = (ROW-NO - 0.5) * CELL
               EVALUATE KIND-NOW
                   WHEN TAPE-DRIVE PERFORM LAY-A-TAPE-DRIVE
                   WHEN PROCESSOR  PERFORM LAY-A-PROCESSOR-FRAME
                   WHEN DISK-DRIVE PERFORM LAY-A-DISK-DRIVE
                   WHEN LINE-PRINTER PERFORM LAY-A-PRINTER
                   WHEN DESK       PERFORM LAY-A-DESK
                   WHEN READER     PERFORM LAY-A-CARD-READER
               END-EVALUATE
           END-IF.

      * A tape drive: a tall cabinet, its reels behind glass.
       LAY-A-TAPE-DRIVE.
           MOVE 0.82 TO NB-ACROSS
           MOVE 1.86 TO NB-UP
           MOVE 0.72 TO NB-DEEP
           MOVE 0.04 TO NB-BACK
           MOVE 0 TO NB-LIFT
           MOVE TAPE TO NB-FRONT
           MOVE STEEL TO NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX.

      * A frame of the processor. Frames side by side touch, and
      * make one long machine with lamps all along its front.
       LAY-A-PROCESSOR-FRAME.
           MOVE 0.9 TO NB-ACROSS
           MOVE 1.78 TO NB-UP
           MOVE 0.8 TO NB-DEEP
           MOVE 0.02 TO NB-BACK
           MOVE 0 TO NB-LIFT
           MOVE PANEL TO NB-FRONT
           MOVE STEEL TO NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX.

      * A disk drive: waist high, with a smoked lid over the pack.
       LAY-A-DISK-DRIVE.
           MOVE 0.8 TO NB-ACROSS
           MOVE 0.86 TO NB-UP
           MOVE 0.76 TO NB-DEEP
           MOVE 0.04 TO NB-BACK
           MOVE 0 TO NB-LIFT
           MOVE FASCIA TO NB-FRONT
           MOVE STEEL TO NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX
           MOVE 0.6 TO NB-ACROSS
           MOVE 0.15 TO NB-UP
           MOVE 0.58 TO NB-DEEP
           MOVE 0.08 TO NB-BACK
           MOVE 0.86 TO NB-LIFT
           MOVE PLATTER TO NB-FRONT NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX.

      * A line printer, and its paper coming up out of the top.
       LAY-A-PRINTER.
           MOVE 0.86 TO NB-ACROSS
           MOVE 1.06 TO NB-UP
           MOVE 0.74 TO NB-DEEP
           MOVE 0.04 TO NB-BACK
           MOVE 0 TO NB-LIFT
           MOVE FASCIA TO NB-FRONT
           MOVE STEEL TO NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX
           MOVE 0.6 TO NB-ACROSS
           MOVE 0.62 TO NB-UP
           MOVE 0.008 TO NB-DEEP
           MOVE 0.14 TO NB-BACK
           MOVE 1.06 TO NB-LIFT
           MOVE PAPER TO NB-FRONT NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX.

      * The operator's desk: a screen on it, and a keyboard.
       LAY-A-DESK.
           MOVE 0.88 TO NB-ACROSS
           MOVE 0.74 TO NB-UP
           MOVE 0.8 TO NB-DEEP
           MOVE 0 TO NB-BACK NB-LIFT
           MOVE STEEL TO NB-FRONT NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX
           MOVE 0.46 TO NB-ACROSS
           MOVE 0.4 TO NB-UP
           MOVE 0.44 TO NB-DEEP
           MOVE 0.14 TO NB-BACK
           MOVE 0.74 TO NB-LIFT
           MOVE GLASS-SCREEN TO NB-FRONT
           MOVE STEEL TO NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX
           MOVE 0.5 TO NB-ACROSS
           MOVE 0.035 TO NB-UP
           MOVE 0.18 TO NB-DEEP
           MOVE -0.26 TO NB-BACK
           MOVE 0.74 TO NB-LIFT
           MOVE STEEL TO NB-FRONT NB-SIDES
           MOVE KEYS TO NB-TOP
           PERFORM PUT-DOWN-THE-BOX.

      * A card reader, with its hopper of cards on top.
       LAY-A-CARD-READER.
           MOVE 0.84 TO NB-ACROSS
           MOVE 1.0 TO NB-UP
           MOVE 0.66 TO NB-DEEP
           MOVE 0.1 TO NB-BACK
           MOVE 0 TO NB-LIFT
           MOVE FASCIA TO NB-FRONT
           MOVE STEEL TO NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX
           MOVE 0.24 TO NB-ACROSS
           MOVE 0.2 TO NB-UP
           MOVE 0.2 TO NB-DEEP
           MOVE 0.16 TO NB-BACK
           MOVE 1.0 TO NB-LIFT
           MOVE STEEL TO NB-FRONT NB-TOP NB-SIDES
           PERFORM PUT-DOWN-THE-BOX.

      * Put NEXT-BOX down in this square, set back from the aisle.
       PUT-DOWN-THE-BOX.
           IF BOX-COUNT < 600
               ADD 1 TO BOX-COUNT
           END-IF
           MOVE MIDDLE-X TO BOX-X(BOX-COUNT)
           MOVE NB-LIFT TO BOX-Y(BOX-COUNT)
           IF FACES = 1
               COMPUTE BOX-Z(BOX-COUNT) = MIDDLE-Z - NB-BACK
           ELSE
               COMPUTE BOX-Z(BOX-COUNT) = MIDDLE-Z + NB-BACK
           END-IF
           MOVE NB-ACROSS TO BOX-W(BOX-COUNT)
           MOVE NB-UP TO BOX-H(BOX-COUNT)
           MOVE NB-DEEP TO BOX-D(BOX-COUNT)
           MOVE FACES TO BOX-FACING(BOX-COUNT)
           MOVE NB-FRONT TO BOX-FRONT(BOX-COUNT)
           MOVE NB-TOP TO BOX-TOP(BOX-COUNT)
           MOVE NB-SIDES TO BOX-SIDES(BOX-COUNT)
           MOVE KIND-NOW TO BOX-KIND(BOX-COUNT)
           MOVE MACHINES-OF(KIND-NOW) TO BOX-MACHINE(BOX-COUNT).
