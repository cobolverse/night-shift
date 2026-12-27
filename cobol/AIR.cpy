      * AIR: the light in the room that isn't a lamp, and the film.
      * These are dials: the page can turn them while it runs. Every
      * material COPYs them into its WORKING-STORAGE.
       01 EXPOSURE                 COMP-1 VALUE 1.3.
          88 EXPOSURE-RANGE        VALUE 0.2 THRU 4.
      * Light bounced off the ceiling, and off the floor.
       01 SKY-R                    COMP-1 VALUE 0.030.
       01 SKY-G                    COMP-1 VALUE 0.034.
       01 SKY-B                    COMP-1 VALUE 0.042.
       01 GROUND-R                 COMP-1 VALUE 0.075.
       01 GROUND-G                 COMP-1 VALUE 0.078.
       01 GROUND-B                 COMP-1 VALUE 0.074.
      * The ceiling lights: a fixture every TUBE-PITCH metres each
      * way, two tubes to a fixture. At three in the morning only
      * some of them are on.
       01 TUBES-LIT                COMP-1 VALUE 0.45.
          88 TUBES-LIT-RANGE       VALUE 0 THRU 1.
       01 TUBE-POWER               COMP-1 VALUE 9.6.
          88 TUBE-POWER-RANGE      VALUE 0 THRU 20.
       01 TUBE-PITCH-X             COMP-1 VALUE 2.7.
       01 TUBE-PITCH-Z             COMP-1 VALUE 1.8.
       01 TUBE-LENGTH              COMP-1 VALUE 1.2.
       01 TUBE-WARM-R              COMP-1 VALUE 0.92.
       01 TUBE-WARM-G              COMP-1 VALUE 1.0.
       01 TUBE-WARM-B              COMP-1 VALUE 0.94.
