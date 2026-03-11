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
