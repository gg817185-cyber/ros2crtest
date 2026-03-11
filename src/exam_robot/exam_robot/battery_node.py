"""
Узел BatteryNode — имитация разряда аккумулятора робота.

Публикует:
  /battery_level  (std_msgs/Float32)  — текущий уровень заряда [0.0 .. 100.0]

Параметры:
  discharge_rate  (float, default=1.0)  — скорость разряда в %/сек

Частота публикации: 1 Hz
"""

import rclpy
from rclpy.node import Node
from std_msgs.msg import Float32


class BatteryNode(Node):
    """Узел-имитатор батареи робота."""

    def __init__(self):
        super().__init__('battery_node')

        # ── Параметры узла (Бонус 2) ──────────────────────────────────
        self.declare_parameter('discharge_rate', 1.0)
        self._discharge_rate: float = (
            self.get_parameter('discharge_rate').get_parameter_value().double_value
        )

        # ── Начальное состояние ───────────────────────────────────────
        self._battery_level: float = 100.0   # начальный заряд, %
        self._next_log_threshold: float = 90.0  # порог следующего лога

        # ── Издатель ──────────────────────────────────────────────────
        self._publisher = self.create_publisher(Float32, '/battery_level', 10)

        # ── Таймер 1 Hz ───────────────────────────────────────────────
        self._timer = self.create_timer(1.0, self._timer_callback)

        self.get_logger().info(
            f'BatteryNode запущен. discharge_rate={self._discharge_rate}%/сек'
        )

    def _timer_callback(self) -> None:
        """Вызывается каждую секунду: уменьшает заряд и публикует значение."""

        # Уменьшаем заряд, не допуская отрицательных значений
        self._battery_level = max(0.0, self._battery_level - self._discharge_rate)

        # Публикуем текущий уровень
        msg = Float32()
        msg.data = self._battery_level
        self._publisher.publish(msg)

        # Логируем каждые 10% снижения
        if self._battery_level <= self._next_log_threshold:
            self.get_logger().info(f'Battery: {self._battery_level:.1f}%')
            self._next_log_threshold -= 10.0

        # Предупреждение при полном разряде
        if self._battery_level <= 0.0:
            self.get_logger().warn('Battery: FULLY DISCHARGED (0%)')


def main(args=None) -> None:
    """Точка входа узла battery_node."""
    rclpy.init(args=args)
    node = BatteryNode()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info('battery_node остановлен пользователем.')
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()
