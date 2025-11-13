# Shortened Answers for Google Form

## Component Description

The system has three components: **Publisher (User Service)** - a stateless HTTP service that creates users in PostgreSQL and publishes "UserRegistered" events to the Main Queue (Kafka/RabbitMQ/SQS). **Queue** - a durable buffer with visibility timeouts, retry mechanisms, and automatic DLQ routing after N failures. **Consumer (Email Worker)** - horizontally scalable workers that poll messages, check idempotency in PostgreSQL to prevent duplicates, and send emails via Email Service (SendGrid/SES).

## Flow Explanation - Successful and Failed Delivery Handling

**Successful flow:** User signs up → Publisher creates user and publishes event → Worker polls message, checks idempotency, sends email → On success (HTTP 200), worker logs to PostgreSQL, sends metrics, deletes message. **Failed flow:** If Email Service returns 500/timeout, message remains in queue and retries up to N times with exponential backoff. After max retries, message moves to DLQ, triggering CloudWatch/Datadog alerts. Idempotency checks prevent duplicate sends during retries. DLQ messages can be manually reprocessed after root cause resolution.

## Monitoring and Alerting Plan

Metrics tracked: DLQ message count (alert > 10), retry rates (alert if > 50% require retries), email service error rates (alert on 5xx > 1%), worker latency (p95 > 5s), and queue depth (alert if > 1000 messages). Metrics sent to CloudWatch/Datadog trigger alerts when DLQ accumulates or retry rates spike, indicating systemic failures. Centralized logging (ELK/CloudWatch Logs) captures structured logs with event IDs, user IDs, and error details for troubleshooting. Health checks and circuit breakers prevent cascading failures by pausing consumption when Email Service is down.

## Supporting Different Email Types

Events include a `message_type` field (e.g., "user_registered", "password_reset_requested") in the payload. Workers use a template resolver to select email templates by type and a template engine (Jinja2/Handlebars) to render content. Idempotency uses composite keys (`message_type` + `user_id`/`order_id`) ensuring each email type is sent exactly once per context. PostgreSQL email log includes `email_type` column for auditing. This maintains reliability guarantees (no loss, no duplicates, retries, DLQ) across all email types while allowing new types without infrastructure changes.

