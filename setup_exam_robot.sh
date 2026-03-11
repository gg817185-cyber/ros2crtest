#!/bin/bash
# =============================================================================
# setup_exam_robot.sh — создаёт полный проект exam_robot в ~/ros2_ws/src/
# Использование: bash setup_exam_robot.sh
# =============================================================================

set -e  # остановить скрипт при любой ошибке

# ── Корневая папка проекта ────────────────────────────────────────────────────
PKG_ROOT="${HOME}/ros2_ws/src/exam_robot"

echo "======================================================="
echo "  Создание проекта exam_robot"
echo "  Папка: ${PKG_ROOT}"
echo "======================================================="

# ── Создаём структуру директорий ─────────────────────────────────────────────
mkdir -p "${PKG_ROOT}/exam_robot"
mkdir -p "${PKG_ROOT}/urdf"
mkdir -p "${PKG_ROOT}/launch"
mkdir -p "${PKG_ROOT}/rviz"
mkdir -p "${PKG_ROOT}/resource"

echo "[1/13] Директории созданы"

# =============================================================================
# resource/exam_robot  (маркер для ament)
# =============================================================================
touch "${PKG_ROOT}/resource/exam_robot"
echo "[2/13] resource/exam_robot"

# =============================================================================
# package.xml
# =============================================================================
cat > "${PKG_ROOT}/package.xml" << 'EOF'
<?xml version="1.0"?>
<?xml-model href="http://download.ros.org/schema/package_format3.xsd" schematypens="http://www.w3.org/2001/XMLSchema"?>
<package format="3">
  <name>exam_robot</name>
  <version>1.0.0</version>
  <description>
    Учебный пакет ROS 2 Jazzy — контрольная работа.
    Реализует систему из 4 взаимодействующих узлов:
    battery_node, distance_sensor, status_display, robot_controller.
  </description>

  <maintainer email="student@example.com">Student</maintainer>
  <license>Apache-2.0</license>

  <buildtool_depend>ament_python</buildtool_depend>

  <depend>rclpy</depend>
  <depend>std_msgs</depend>
  <depend>geometry_msgs</depend>
  <depend>sensor_msgs</depend>
  <depend>urdf</depend>
  <depend>robot_state_publisher</depend>
  <depend>joint_state_publisher</depend>
  <depend>xacro</depend>

  <exec_depend>launch</exec_depend>
  <exec_depend>launch_ros</exec_depend>

  <test_depend>ament_copyright</test_depend>
  <test_depend>ament_flake8</test_depend>
  <test_depend>ament_pep257</test_depend>
  <test_depend>python3-pytest</test_depend>

  <export>
    <build_type>ament_python</build_type>
  </export>
</package>
EOF
echo "[3/13] package.xml"

# =============================================================================
# setup.cfg
# =============================================================================
cat > "${PKG_ROOT}/setup.cfg" << 'EOF'
[develop]
script_dir=$base/lib/exam_robot

[install]
install_scripts=$base/lib/exam_robot
EOF
echo "[4/13] setup.cfg"

# =============================================================================
# setup.py
# =============================================================================
cat > "${PKG_ROOT}/setup.py" << 'EOF'
import os
from glob import glob
from setuptools import find_packages, setup

package_name = 'exam_robot'

setup(
    name=package_name,
    version='1.0.0',
    packages=find_packages(exclude=['test']),
    data_files=[
        ('share/ament_index/resource_index/packages',
            ['resource/' + package_name]),
        ('share/' + package_name, ['package.xml']),
        (os.path.join('share', package_name, 'launch'),
            glob('launch/*.py')),
        (os.path.join('share', package_name, 'urdf'),
            glob('urdf/*.urdf')),
        (os.path.join('share', package_name, 'rviz'),
            glob('rviz/*.rviz')),
    ],
    install_requires=['setuptools'],
    zip_safe=True,
    maintainer='Student',
    maintainer_email='student@example.com',
    description='Учебный робот — контрольная ROS 2 Jazzy',
    license='Apache-2.0',
    tests_require=['pytest'],
    entry_points={
        'console_scripts': [
            'battery_node     = exam_robot.battery_node:main',
            'distance_sensor  = exam_robot.distance_sensor:main',
            'status_display   = exam_robot.status_display:main',
            'robot_controller = exam_robot.robot_controller:main',
        ],
    },
)
EOF
echo "[5/13] setup.py"

# =============================================================================
# exam_robot/__init__.py
# =============================================================================
cat > "${PKG_ROOT}/exam_robot/__init__.py" << 'EOF'
# Пакет exam_robot — учебная система ROS 2 Jazzy
EOF
echo "[6/13] exam_robot/__init__.py"

# =============================================================================
# exam_robot/battery_node.py
# =============================================================================
cat > "${PKG_ROOT}/exam_robot/battery_node.py" << 'EOF'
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
EOF
echo "[7/13] exam_robot/battery_node.py"

# =============================================================================
# exam_robot/distance_sensor.py
# =============================================================================
cat > "${PKG_ROOT}/exam_robot/distance_sensor.py" << 'EOF'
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
EOF
echo "[8/13] exam_robot/distance_sensor.py"

# =============================================================================
# exam_robot/status_display.py
# =============================================================================
cat > "${PKG_ROOT}/exam_robot/status_display.py" << 'EOF'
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
EOF
echo "[9/13] exam_robot/status_display.py"

# =============================================================================
# exam_robot/robot_controller.py
# =============================================================================
cat > "${PKG_ROOT}/exam_robot/robot_controller.py" << 'EOF'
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
EOF
echo "[10/13] exam_robot/robot_controller.py"

# =============================================================================
# urdf/exam_robot.urdf
# =============================================================================
cat > "${PKG_ROOT}/urdf/exam_robot.urdf" << 'EOF'
<?xml version="1.0"?>
<!--
  URDF-модель учебного робота exam_robot.
  Структура:
    base_link  (корпус, синий box 0.4×0.3×0.1 м)
      ├── left_wheel_joint  → left_wheel   (continuous, ось Z)
      ├── right_wheel_joint → right_wheel  (continuous, ось Z)
      └── sensor_joint      → sensor_link  (fixed)
-->
<robot name="exam_robot">

  <!-- ── Материалы ──────────────────────────────────────────────── -->
  <material name="blue">  <color rgba="0.0 0.0 0.8 1.0"/> </material>
  <material name="black"> <color rgba="0.0 0.0 0.0 1.0"/> </material>
  <material name="red">   <color rgba="0.8 0.0 0.0 1.0"/> </material>

  <!-- ── base_link — корпус (синий box 0.4 × 0.3 × 0.1 м) ──────── -->
  <link name="base_link">
    <visual>
      <geometry><box size="0.4 0.3 0.1"/></geometry>
      <origin xyz="0 0 0" rpy="0 0 0"/>
      <material name="blue"/>
    </visual>
    <collision>
      <geometry><box size="0.4 0.3 0.1"/></geometry>
      <origin xyz="0 0 0" rpy="0 0 0"/>
    </collision>
    <inertial>
      <mass value="2.0"/>
      <inertia ixx="0.0158" ixy="0" ixz="0" iyy="0.0283" iyz="0" izz="0.0408"/>
    </inertial>
  </link>

  <!-- ── left_wheel — левое колесо (чёрный цилиндр r=0.08, h=0.04) ─ -->
  <!-- rpy="1.5708 0 0" поворачивает цилиндр в вертикальную плоскость  -->
  <link name="left_wheel">
    <visual>
      <geometry><cylinder radius="0.08" length="0.04"/></geometry>
      <origin xyz="0 0 0" rpy="1.5708 0 0"/>
      <material name="black"/>
    </visual>
    <collision>
      <geometry><cylinder radius="0.08" length="0.04"/></geometry>
      <origin xyz="0 0 0" rpy="1.5708 0 0"/>
    </collision>
    <inertial>
      <mass value="0.3"/>
      <inertia ixx="0.0005" ixy="0" ixz="0" iyy="0.0005" iyz="0" izz="0.001"/>
    </inertial>
  </link>

  <!-- ── right_wheel — правое колесо ───────────────────────────── -->
  <link name="right_wheel">
    <visual>
      <geometry><cylinder radius="0.08" length="0.04"/></geometry>
      <origin xyz="0 0 0" rpy="1.5708 0 0"/>
      <material name="black"/>
    </visual>
    <collision>
      <geometry><cylinder radius="0.08" length="0.04"/></geometry>
      <origin xyz="0 0 0" rpy="1.5708 0 0"/>
    </collision>
    <inertial>
      <mass value="0.3"/>
      <inertia ixx="0.0005" ixy="0" ixz="0" iyy="0.0005" iyz="0" izz="0.001"/>
    </inertial>
  </link>

  <!-- ── sensor_link — датчик расстояния (красный box 5×5×5 см) ── -->
  <link name="sensor_link">
    <visual>
      <geometry><box size="0.05 0.05 0.05"/></geometry>
      <origin xyz="0 0 0" rpy="0 0 0"/>
      <material name="red"/>
    </visual>
    <collision>
      <geometry><box size="0.05 0.05 0.05"/></geometry>
      <origin xyz="0 0 0" rpy="0 0 0"/>
    </collision>
    <inertial>
      <mass value="0.05"/>
      <inertia ixx="0.00001" ixy="0" ixz="0" iyy="0.00001" iyz="0" izz="0.00001"/>
    </inertial>
  </link>

  <!-- ── left_wheel_joint — continuous, ось Z ──────────────────── -->
  <joint name="left_wheel_joint" type="continuous">
    <parent link="base_link"/>
    <child  link="left_wheel"/>
    <origin xyz="0.0 0.17 0.0" rpy="0 0 0"/>
    <axis xyz="0 0 1"/>
  </joint>

  <!-- ── right_wheel_joint — continuous, ось Z ─────────────────── -->
  <joint name="right_wheel_joint" type="continuous">
    <parent link="base_link"/>
    <child  link="right_wheel"/>
    <origin xyz="0.0 -0.17 0.0" rpy="0 0 0"/>
    <axis xyz="0 0 1"/>
  </joint>

  <!-- ── sensor_joint — fixed (x=+0.2, z=+0.08 от корпуса) ──────── -->
  <joint name="sensor_joint" type="fixed">
    <parent link="base_link"/>
    <child  link="sensor_link"/>
    <origin xyz="0.2 0.0 0.08" rpy="0 0 0"/>
  </joint>

</robot>
EOF
echo "[11/13] urdf/exam_robot.urdf"

# =============================================================================
# launch/robot_system.launch.py
# =============================================================================
cat > "${PKG_ROOT}/launch/robot_system.launch.py" << 'EOF'
"""
Launch-файл для запуска всей системы exam_robot.

Запускает:
  1. battery_node        — имитация батареи
  2. distance_sensor     — имитация дальномера
  3. status_display      — агрегация статуса
  4. robot_controller    — управление движением
  5. robot_state_publisher — TF из URDF
  6. joint_state_publisher — /joint_states для колёс

Параметры launch:
  discharge_rate  → battery_node   (default 1.0 %/сек)
  max_speed       → robot_controller (default 0.3 м/с)
"""

import os
from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node


def generate_launch_description() -> LaunchDescription:

    # ── Путь к URDF и его содержимое ──────────────────────────────────
    pkg_share = get_package_share_directory('exam_robot')
    urdf_path = os.path.join(pkg_share, 'urdf', 'exam_robot.urdf')

    with open(urdf_path, 'r') as f:
        robot_description = f.read()

    # ── Аргументы запуска (Бонус 2) ───────────────────────────────────
    discharge_rate_arg = DeclareLaunchArgument(
        'discharge_rate', default_value='1.0',
        description='Скорость разряда батареи, %/сек'
    )
    max_speed_arg = DeclareLaunchArgument(
        'max_speed', default_value='0.3',
        description='Максимальная линейная скорость робота, м/с'
    )

    # ── Узлы ──────────────────────────────────────────────────────────
    battery_node = Node(
        package='exam_robot', executable='battery_node',
        name='battery_node', output='screen',
        parameters=[{'discharge_rate': LaunchConfiguration('discharge_rate')}]
    )

    distance_sensor_node = Node(
        package='exam_robot', executable='distance_sensor',
        name='distance_sensor', output='screen',
    )

    status_display_node = Node(
        package='exam_robot', executable='status_display',
        name='status_display', output='screen',
    )

    robot_controller_node = Node(
        package='exam_robot', executable='robot_controller',
        name='robot_controller', output='screen',
        parameters=[{'max_speed': LaunchConfiguration('max_speed')}]
    )

    robot_state_publisher_node = Node(
        package='robot_state_publisher', executable='robot_state_publisher',
        name='robot_state_publisher', output='screen',
        parameters=[{'robot_description': robot_description}]
    )

    joint_state_publisher_node = Node(
        package='joint_state_publisher', executable='joint_state_publisher',
        name='joint_state_publisher', output='screen',
    )

    return LaunchDescription([
        discharge_rate_arg,
        max_speed_arg,
        battery_node,
        distance_sensor_node,
        status_display_node,
        robot_controller_node,
        robot_state_publisher_node,
        joint_state_publisher_node,
    ])
EOF
echo "[12/13] launch/robot_system.launch.py"

# =============================================================================
# README.md
# =============================================================================
cat > "${PKG_ROOT}/README.md" << 'EOF'
# Exam Robot — Учебный проект ROS 2 Jazzy

## Быстрый старт

```bash
cd ~/ros2_ws
colcon build --packages-select exam_robot
source install/setup.bash
ros2 launch exam_robot robot_system.launch.py
```

## Запуск с параметрами (бонус)

```bash
ros2 launch exam_robot robot_system.launch.py discharge_rate:=2.0 max_speed:=0.5
```

## Архитектура

```
battery_node (1Hz) ──/battery_level──► status_display (2Hz) ──/robot_status──► robot_controller (10Hz)
distance_sensor (5Hz) ──/distance──►  status_display          robot_controller ──/cmd_vel──► distance_sensor
robot_state_publisher ←── URDF ──────────────────────────────────────────────────────────────────────────
```

### Топики

| Топик              | Тип                     | Частота |
|--------------------|-------------------------|---------|
| /battery_level     | std_msgs/Float32        | 1 Hz    |
| /distance          | std_msgs/Float32        | 5 Hz    |
| /robot_status      | std_msgs/String         | 2 Hz    |
| /cmd_vel           | geometry_msgs/Twist     | 10 Hz   |
| /robot_description | std_msgs/String         | latched |
| /joint_states      | sensor_msgs/JointState  | —       |

### Логика статусов

| Условие                            | Статус                    |
|------------------------------------|---------------------------|
| battery >= 20% И distance >= 1.0м  | ALL OK                    |
| battery < 20%                      | WARNING: Low battery      |
| distance < 1.0м                    | WARNING: Obstacle close   |
| battery < 10% ИЛИ distance < 0.7м  | CRITICAL                  |

## Тестирование

```bash
# Частоты публикации
ros2 topic hz /battery_level    # ~1.0 Hz
ros2 topic hz /distance         # ~5.0 Hz
ros2 topic hz /robot_status     # ~2.0 Hz
ros2 topic hz /cmd_vel          # ~10.0 Hz

# Просмотр сообщений
ros2 topic echo /robot_status
ros2 topic echo /cmd_vel

# TF-дерево (создаёт frames.pdf)
ros2 run tf2_tools view_frames

# Список узлов
ros2 node list
```

## RViz (бонус)

```bash
ros2 run rviz2 rviz2 -d $(ros2 pkg prefix exam_robot)/share/exam_robot/rviz/exam_robot.rviz
```
EOF
echo "[13/13] README.md"

# =============================================================================
# Итог
# =============================================================================
echo ""
echo "======================================================="
echo "  Проект создан успешно!"
echo "======================================================="
echo ""
echo "Структура:"
find "${PKG_ROOT}" -type f | sort | sed "s|${PKG_ROOT}/|  |"
echo ""
echo "Следующий шаг — сборка:"
echo "  cd ~/ros2_ws"
echo "  colcon build --packages-select exam_robot"
echo "  source install/setup.bash"
echo "  ros2 launch exam_robot robot_system.launch.py"
