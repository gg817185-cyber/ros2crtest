"""
Узел RobotController — управляет движением робота на основе статуса системы.

Подписывается:
  /robot_status  (std_msgs/String)

Публикует:
  /cmd_vel  (geometry_msgs/Twist)  — 10 Hz

Таблица поведения:
  "ALL OK"                 →  linear.x=0.3,  angular.z=0.0
  "WARNING: Low battery"   →  linear.x=0.1,  angular.z=0.0
  "WARNING: Obstacle close"→  linear.x=0.0,  angular.z=0.5
  "CRITICAL"               →  linear.x=0.0,  angular.z=0.0

Параметры:
  max_speed  (float, default=0.3)  — максимальная линейная скорость м/с
"""

import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from geometry_msgs.msg import Twist

STATUS_ALL_OK        = 'ALL OK'
STATUS_WARN_BATTERY  = 'WARNING: Low battery'
STATUS_WARN_OBSTACLE = 'WARNING: Obstacle close'
STATUS_CRITICAL      = 'CRITICAL'


class RobotController(Node):
    """Управляющий узел — реактивное поведение робота."""

    def __init__(self):
        super().__init__('robot_controller')

        # ── Параметры узла (Бонус 2) ──────────────────────────────────
        self.declare_parameter('max_speed', 0.3)
        self._max_speed: float = (
            self.get_parameter('max_speed').get_parameter_value().double_value
        )

        self._current_status: str = STATUS_ALL_OK
        self._current_mode: str = ''

        # ── Подписчик на статус ───────────────────────────────────────
        self.create_subscription(String, '/robot_status', self._status_callback, 10)

        # ── Издатель команд скорости ──────────────────────────────────
        self._cmd_vel_pub = self.create_publisher(Twist, '/cmd_vel', 10)

        # ── Таймер 10 Hz (период = 0.1 сек) ──────────────────────────
        self.create_timer(0.1, self._timer_callback)

        self.get_logger().info(f'RobotController запущен. max_speed={self._max_speed} м/с')

    def _status_callback(self, msg: String) -> None:
        """Сохраняем последний статус от StatusDisplay."""
        self._current_status = msg.data

    def _compute_cmd_vel(self) -> Twist:
        """Формирует команду скорости по текущему статусу."""
        cmd = Twist()

        if self._current_status == STATUS_ALL_OK:
            cmd.linear.x = self._max_speed
            cmd.angular.z = 0.0
            mode = 'ДВИЖЕНИЕ ВПЕРЁД'

        elif self._current_status == STATUS_WARN_BATTERY:
            cmd.linear.x = self._max_speed / 3.0   # 0.1 при max_speed=0.3
            cmd.angular.z = 0.0
            mode = 'МЕДЛЕННОЕ ДВИЖЕНИЕ (низкий заряд)'

        elif self._current_status == STATUS_WARN_OBSTACLE:
            cmd.linear.x = 0.0
            cmd.angular.z = 0.5
            mode = 'ПОВОРОТ НА МЕСТЕ (препятствие)'

        else:
            # CRITICAL — полная остановка
            cmd.linear.x = 0.0
            cmd.angular.z = 0.0
            mode = 'ПОЛНАЯ ОСТАНОВКА (CRITICAL)'

        # Логируем только при смене режима
        if mode != self._current_mode:
            self.get_logger().info(
                f'Режим изменён: [{self._current_mode}] → [{mode}] '
                f'(статус="{self._current_status}")'
            )
            self._current_mode = mode

        return cmd

    def _timer_callback(self) -> None:
        """Вычисляет и публикует команду скорости (10 Hz)."""
        self._cmd_vel_pub.publish(self._compute_cmd_vel())


def main(args=None) -> None:
    """Точка входа узла robot_controller."""
    rclpy.init(args=args)
    node = RobotController()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info('robot_controller остановлен пользователем.')
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()
