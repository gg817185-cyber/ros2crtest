"""
Узел StatusDisplay — агрегирует данные сенсоров и публикует статус робота.

Подписывается:
  /battery_level  (std_msgs/Float32)
  /distance       (std_msgs/Float32)

Публикует:
  /robot_status  (std_msgs/String)  — 2 Hz

Таблица статусов (приоритет сверху вниз):
  battery < 10%  ИЛИ  distance < 0.7м  →  "CRITICAL"
  battery < 20%                         →  "WARNING: Low battery"
  distance < 1.0м                       →  "WARNING: Obstacle close"
  иначе                                 →  "ALL OK"
"""

import rclpy
from rclpy.node import Node
from std_msgs.msg import Float32, String

STATUS_ALL_OK        = 'ALL OK'
STATUS_WARN_BATTERY  = 'WARNING: Low battery'
STATUS_WARN_OBSTACLE = 'WARNING: Obstacle close'
STATUS_CRITICAL      = 'CRITICAL'


class StatusDisplay(Node):
    """Узел публикации комплексного статуса робота."""

    def __init__(self):
        super().__init__('status_display')

        self._battery: float = 100.0
        self._distance: float = 3.0
        self._current_status: str = STATUS_ALL_OK

        # ── Подписчики ────────────────────────────────────────────────
        self.create_subscription(Float32, '/battery_level', self._battery_callback, 10)
        self.create_subscription(Float32, '/distance',      self._distance_callback, 10)

        # ── Издатель ──────────────────────────────────────────────────
        self._status_pub = self.create_publisher(String, '/robot_status', 10)

        # ── Таймер 2 Hz (период = 0.5 сек) ────────────────────────────
        self.create_timer(0.5, self._timer_callback)

        self.get_logger().info('StatusDisplay запущен.')

    def _battery_callback(self, msg: Float32) -> None:
        self._battery = msg.data

    def _distance_callback(self, msg: Float32) -> None:
        self._distance = msg.data

    def _compute_status(self) -> str:
        """Вычисляет статус по приоритетной таблице."""
        if self._battery < 10.0 or self._distance < 0.7:
            return STATUS_CRITICAL
        if self._battery < 20.0:
            return STATUS_WARN_BATTERY
        if self._distance < 1.0:
            return STATUS_WARN_OBSTACLE
        return STATUS_ALL_OK

    def _timer_callback(self) -> None:
        """Вычисляет статус, логирует изменения и публикует (2 Hz)."""
        new_status = self._compute_status()

        # Логируем только при смене статуса
        if new_status != self._current_status:
            self.get_logger().info(
                f'Статус изменился: [{self._current_status}] → [{new_status}] '
                f'(battery={self._battery:.1f}%, distance={self._distance:.2f}м)'
            )
            self._current_status = new_status

        msg = String()
        msg.data = self._current_status
        self._status_pub.publish(msg)


def main(args=None) -> None:
    """Точка входа узла status_display."""
    rclpy.init(args=args)
    node = StatusDisplay()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info('status_display остановлен пользователем.')
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()
