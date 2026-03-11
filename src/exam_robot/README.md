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
