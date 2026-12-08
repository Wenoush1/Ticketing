CREATE TABLE events(
    id uuid PRIMARY KEY
);

CREATE TABLE seats(
    id uuid PRIMARY KEY,
    event_id uuid NOT NULL,

    CONSTRAINT fk_seat_event
    FOREIGN KEY (event_id)
    REFERENCES events(id) ON DELETE RESTRICT
);

CREATE INDEX ON seats (event_id);