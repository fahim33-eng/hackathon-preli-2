# Component Description and Flow Explanation

## Component Description and Flow Explanation

**Component Description:**

The system has three components: **Publisher (User Service)** - a stateless HTTP service that creates users in PostgreSQL and publishes "UserRegistered" events to the Main Queue (Kafka/RabbitMQ/SQS). **Queue** - a durable buffer with visibility timeouts, retry mechanisms, and automatic DLQ routing after N failures. **Consumer (Email Worker)** - horizontally scalable workers that poll messages, check idempotency in PostgreSQL to prevent duplicates, and send emails via Email Service (SendGrid/SES).

**Flow Explanation - Successful and Failed Delivery Handling:**

**Successful flow:** User signs up → Publisher creates user and publishes event → Worker polls message, checks idempotency, sends email → On success (HTTP 200), worker logs to PostgreSQL, sends metrics, deletes message. **Failed flow:** If Email Service returns 500/timeout, message remains in queue and retries up to N times with exponential backoff. After max retries, message moves to DLQ, triggering CloudWatch/Datadog alerts. Idempotency checks prevent duplicate sends during retries. DLQ messages can be manually reprocessed after root cause resolution.

