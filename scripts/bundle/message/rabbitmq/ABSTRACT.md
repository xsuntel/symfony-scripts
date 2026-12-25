# Scripts - Console Commands

## Message - RabbitMQ

`_install.sh` installs `rabbitmq-server` on Linux (apt, `systemctl enable` / `start`) and enables the plugins
`rabbitmq_management` + `rabbitmq_stream_management` in dev, only `rabbitmq_stream_management` in prod. On macOS it
installs the Homebrew `rabbitmq-c` library and `rabbitmq` service. The dev Docker stack runs its own broker
(`scripts/containers/dev/message/rabbitmq/`).

### Connect

* CLI

```bash
sudo rabbitmqctl status
sudo rabbitmqctl list_queues name messages consumers
sudo rabbitmq-plugins list
```

* Management UI — meant for dev. In prod `_install.sh` enables only `rabbitmq_stream_management`, but that plugin depends on
  `rabbitmq_management`, so the UI is on there too: keep port 15672 closed to the outside and check with
  `sudo rabbitmq-plugins list`

```text
http://127.0.0.1:15672
```

## Tools

* [RabbitMQ CLI](https://www.rabbitmq.com/docs/cli)
