"""
Узел DistanceSensor — имитация ультразвукового дальномера.

Публикует:
  /distance  (std_msgs/Float32)  — расстояние до препятствия [0.5 .. 3.0] м

Подписывается:
  /cmd_vel  (geometry_msgs/Twist)  — команды скорости от контроллера

Логика (5 Hz, шаг 0.2 сек):
  linear.x == 0  →  distance = 3.0 м
  linear.x  > 0  →  distance -= 0.2 м  (мин 0.5 м)
  linear.x  < 0  →  distance += 0.2 м  (макс 3.0 м)
"""

import rclpy
from rclpy.node import Node
from std_msgs.msg import Float32
from geometry_msgs.msg import Twist

DISTANCE_MIN = 0.5
DISTANCE_MAX = 3.0
DISTANCE_STEP = 0.2


class DistanceSensor(Node):
    """Узел-имитатор датчика расстояния."""

    def __init__(self):
        super().__init__('distance_sensor')

        self._distance: float = DISTANCE_MAX
        self._linear_x: float = 0.0

        # ── Издатель ──────────────────────────────────────────────────
        self._publisher = self.create_publisher(Float32, '/distance', 10)

        # ── Подписчик на команды скорости ─────────────────────────────
        self._cmd_vel_sub = self.create_subscription(
            Twist, '/cmd_vel', self._cmd_vel_callback, 10
        )

        # ── Таймер 5 Hz (период = 0.2 сек) ────────────────────────────
        self._timer = self.create_timer(0.2, self._timer_callback)

        self.get_logger().info(
            f'DistanceSensor запущен. Диапазон: [{DISTANCE_MIN}м .. {DISTANCE_MAX}м]'
        )

    def _cmd_vel_callback(self, msg: Twist) -> None:
        """Сохраняем linear.x из команды скорости."""
        self._linear_x = msg.linear.x

    def _timer_callback(self) -> None:
        """Обновляет расстояние и публикует его (5 Hz)."""
        if self._linear_x > 0.0:
            # Движемся вперёд — сближаемся с препятствием
            self._distance = max(DISTANCE_MIN, self._distance - DISTANCE_STEP)
        elif self._linear_x < 0.0:
            # Движемся назад — удаляемся от препятствия
            self._distance = min(DISTANCE_MAX, self._distance + DISTANCE_STEP)
        else:
            # Стоим — расстояние сбрасывается к максимуму
            self._distance = DISTANCE_MAX

        msg = Float32()
        msg.data = self._distance
        self._publisher.publish(msg)


def main(args=None) -> None:
    """Точка входа узла distance_sensor."""
    rclpy.init(args=args)
    node = DistanceSensor()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info('distance_sensor остановлен пользователем.')
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()
