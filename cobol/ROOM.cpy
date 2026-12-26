      * ROOM: the floor plan of the machine room, one character to
      * a square of floor, 0.9 m a side, north at the top.
      *
      *   T  a tape drive          C  a frame of the processor
      *   D  a disk drive          P  a line printer
      *   K  the operator's desk   R  a card reader
      *   .  floor to walk on
      *
      * A capital letter faces south, a small one north. Change the
      * plan and press Run: BUILD lays the room out again. If you
      * add rows or columns, change PLAN-ROWS and PLAN-COLUMNS too.
       01 FLOOR-PLAN.
          05 FILLER                PIC X(22) VALUE
             "TTTTTTTT......DDDDDD..".
          05 FILLER                PIC X(22) VALUE
             "......................".
          05 FILLER                PIC X(22) VALUE
             "......................".
          05 FILLER                PIC X(22) VALUE
             "tttttttt......dddddd..".
          05 FILLER                PIC X(22) VALUE
             "......................".
          05 FILLER                PIC X(22) VALUE
             "......................".
          05 FILLER                PIC X(22) VALUE
             "..CCCCCCCC......PP..R.".
          05 FILLER                PIC X(22) VALUE
             "......................".
          05 FILLER                PIC X(22) VALUE
             "......................".
          05 FILLER                PIC X(22) VALUE
             "....kk.......tttttttt.".
          05 FILLER                PIC X(22) VALUE
             "......................".
          05 FILLER                PIC X(22) VALUE
             "......................".
       01 PLAN-TABLE REDEFINES FLOOR-PLAN.
          05 PLAN-ROW OCCURS 12 TIMES PIC X(22).
       78 PLAN-ROWS                VALUE 12.
       78 PLAN-COLUMNS             VALUE 22.
