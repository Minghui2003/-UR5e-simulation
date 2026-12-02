"""Test-only bridge: lets the MATLAB controller code run in GNU Octave against a REAL Webots.

Octave cannot load Webots' MATLAB library (it has no loadlibrary/calllib), so the wb_*.m
files in this folder send each call as one JSON line through a named pipe to this Python
<extern> controller, which executes it with the Webots Python API and answers.
Used only for automated testing in the cloud container (no MATLAB there). On a PC with
MATLAB, Webots runs layup_matlab.m directly and this folder is not used.
Usage (started by wbrpc.m through popen2): webots-controller --robot-name=UR5e bridge.py
Calls arrive as JSON lines on stdin; answers are written to stdout prefixed with '@@'.
"""
import json
import sys

from controller import Supervisor

robot = Supervisor()
objs = [None]                      # handle 0 = NULL


def h(obj):
    if obj is None:
        return 0
    objs.append(obj)
    return len(objs) - 1


def call(fn, a):
    o = lambda i: objs[int(a[i])]
    if fn == 'wb_robot_step':
        return robot.step(int(a[0]))
    if fn == 'wb_robot_get_time':
        return robot.getTime()
    if fn == 'wb_robot_get_basic_time_step':
        return robot.getBasicTimeStep()
    if fn == 'wb_robot_get_device':
        return h(robot.getDevice(a[0]))
    if fn == 'wb_motor_set_velocity':
        return o(0).setVelocity(float(a[1]))
    if fn == 'wb_motor_set_position':
        return o(0).setPosition(float(a[1]))
    if fn == 'wb_position_sensor_enable':
        return o(0).enable(int(a[1]))
    if fn == 'wb_position_sensor_get_value':
        return o(0).getValue()
    if fn == 'wb_supervisor_node_get_from_def':
        return h(robot.getFromDef(a[0]))
    if fn == 'wb_supervisor_node_get_field':
        return h(o(0).getField(a[1]))
    if fn == 'wb_supervisor_field_get_mf_node':
        return h(o(0).getMFNode(int(a[1])))
    if fn == 'wb_supervisor_node_get_position':
        return o(0).getPosition()
    if fn == 'wb_supervisor_field_set_sf_vec3f':
        return o(0).setSFVec3f([float(v) for v in a[1]])
    if fn == 'wb_supervisor_field_set_sf_rotation':
        return o(0).setSFRotation([float(v) for v in a[1]])
    if fn == 'wb_supervisor_field_set_sf_color':
        return o(0).setSFColor([float(v) for v in a[1]])
    if fn == 'wb_supervisor_field_get_sf_vec3f':
        return o(0).getSFVec3f()
    if fn == 'wb_supervisor_field_get_sf_rotation':
        return o(0).getSFRotation()
    if fn == 'wb_supervisor_node_get_contact_points':
        return [{'point': list(c.point), 'node_id': c.node_id} for c in o(0).getContactPoints(bool(a[1]))]
    if fn == 'wb_supervisor_node_get_number_of_contact_points':
        return len(o(0).getContactPoints(bool(a[1])))
    if fn == 'wb_supervisor_node_get_contact_point':
        return list(o(0).getContactPoints(True)[int(a[1])].point)
    if fn == 'wb_supervisor_export_image':
        return robot.exportImage(a[0], int(a[1]))
    if fn == 'wb_supervisor_simulation_quit':
        return robot.simulationQuit(int(a[0]))
    raise ValueError('bridge: unknown function ' + fn)


while True:
    line = sys.stdin.readline()
    if not line:
        break
    msg = json.loads(line)
    try:
        out = call(msg['f'], msg['a'])
        if out is None:
            out = 0
        sys.stdout.write('@@' + json.dumps({'r': out}) + '\n')
    except Exception as e:  # report to Octave instead of dying silently
        sys.stdout.write('@@' + json.dumps({'e': '%s: %s' % (msg['f'], e)}) + '\n')
    sys.stdout.flush()
    if msg['f'] == 'wb_supervisor_simulation_quit':
        break
