      * MACHINES: what the running job is doing to the machines,
      * handed to the GPU each frame. The page writes it as NIGHTLY
      * runs: a tape moves when the job reads a card, a lamp shows a
      * bit of the record in core, a disk seeks when an account is
      * posted, and the red lamp comes on when the job complains.
       01 REELS.
          05 DRIVE-REELS OCCURS 64 TIMES.
             10 SUPPLY-TURN        COMP-1.
             10 TAKE-UP-TURN       COMP-1.
             10 SUPPLY-FULL        COMP-1.
             10 TAPE-LOOP          COMP-1.
       01 LAMPS.
          05 LAMP-ROW OCCURS 8 TIMES.
             10 LAMP-COLUMN OCCURS 512 TIMES.
                15 LAMP-GLOW       COMP-1.
       01 DISKS.
          05 DISK OCCURS 64 TIMES.
             10 DISK-ARM           COMP-1.
             10 DISK-BUSY          COMP-1.
             10 DISK-TURN          COMP-1.
       01 JOB-STATE.
          05 JOB-BUSY              COMP-1.
          05 ALARM                 COMP-1.
          05 PAPER-FEED            COMP-1.
          05 PAPER-LINES           COMP-1.
          05 READER-BUSY           COMP-1.
