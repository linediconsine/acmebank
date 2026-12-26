# Initial Capacity Analysis: 50,000 Users

This is an initial planning note, not a measured capacity guarantee. The
meaning of "50,000 concurrent users" must be agreed before sizing infrastructure:

| Scenario | Initial assessment |
| --- | --- |
| 50,000 signed-in or mostly idle users | Possibly supportable on a well-sized single machine |
| 2,000 continuously active users among 50,000 connected users | Potentially supportable, but load testing is required |
| 50,000 users actively issuing requests together | A single machine is unlikely to provide reliable capacity or availability |
| 50,000 game moves per second | Requires distributed infrastructure and substantial performance engineering |

For example, if 50,000 users issue one request every 30 seconds, the platform
must sustain approximately 1,667 requests per second. At one request every 10
seconds, the requirement rises to approximately 5,000 requests per second.

## Recommended Starting Architecture

Use the following as a baseline for load testing rather than final sizing:

- Four or more Rails/Puma application instances behind a load balancer
- Managed PostgreSQL with backups, point-in-time recovery, and connection pooling
- Redis for shared caching and centralized Rack::Attack rate limits
- A CDN or web server for JavaScript, CSS, images, and other static assets
- Monitoring for request rate, p95/p99 latency, queue time, error rate, CPU,
  memory, database connections, lock waits, and slow queries

The current Rack::Attack limits use an in-memory cache in each Rails process.
With multiple application instances, each instance currently maintains separate
counters. Redis-backed limits are required for one consistent limit across the
platform.

The current defaults are 120 API requests and 20 authentication requests per
IP per minute, plus 5 login attempts per email per minute. At scale, rate
limiting should consider per-token limits as well. Shared carrier NAT, corporate
networks, and public Wi-Fi can cause many legitimate users to appear from one
IP address.

## Single-Machine Considerations

A high-end machine with 32 to 64 CPU cores, 64 to 128 GB of RAM, fast NVMe
storage, PostgreSQL, a TLS reverse proxy, and several Puma instances might
support a large mostly idle population. These figures are illustrative, not
verified requirements.

A single machine remains a single point of failure. It cannot provide normal
availability during host maintenance, database failure, capacity spikes, or
deployment incidents. PostgreSQL, backups, and application instances must be
sized and failure-tested together.

## Required Validation

Before committing to 50,000 concurrent users:

1. Define the expected active-user percentage and traffic interval.
2. Build a realistic mix of login, registration, reading, moves, solves, and
   restarts.
3. Measure 10,000, 25,000, 50,000, and 75,000 simultaneous virtual users.
4. Define acceptable p95/p99 latency and error-rate targets.
5. Test PostgreSQL connection exhaustion, rate limits, lock contention, and
   long-running requests.
6. Test deployment, application restart, cache failure, database failover, and
   backup restoration.
7. Size capacity with measurable headroom for traffic spikes.

Production capacity planning uses PostgreSQL only. SQLite is intentionally
limited to local development and test workflows and is outside the production
analysis. The stateless JWT design is suitable for horizontal scaling, but the
PostgreSQL and rate-limit behavior still require coordinated production
testing.
