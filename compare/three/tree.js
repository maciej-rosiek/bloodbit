import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(1.9, 4.5, 9.4);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 1.5, 0);
controls.enableDamping = true;

const sun = new THREE.DirectionalLight(0xffffff, 3);
sun.position.set(-4, 7, 4);
sun.castShadow = true;
sun.shadow.camera.left = sun.shadow.camera.bottom = -8;
sun.shadow.camera.right = sun.shadow.camera.top = 8;
sun.shadow.mapSize.set(2048, 2048);
scene.add(sun);

function mesh(geometry, color, parent = scene, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial({ color }));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  parent.add(made);
  return made;
}
mesh(new THREE.PlaneGeometry(30, 30), 0xadb5bd).rotation.x = -Math.PI / 2;
const star = mesh(new THREE.SphereGeometry(0.7, 48, 24), 0xffd43b, scene, -2.5, 1.5);
const planet = mesh(new THREE.SphereGeometry(0.3, 48, 24), 0x4dabf7, star, 1.7);
mesh(new THREE.SphereGeometry(0.12, 48, 24), 0xdee2e6, planet, 0.6);

const joints = [];
const part = new THREE.CapsuleGeometry(0.15, 0.9, 12, 48);
for (let i = 0; i < 4; i++) {
  const joint = new THREE.Group();
  joint.position.set(i === 0 ? 2 : 0, i === 0 ? 0.1 : 1, 0);
  (joints.at(-1) ?? scene).add(joint);
  mesh(part, 0xf76707, joint, 0, 0.5);
  joints.push(joint);
}

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
}
addEventListener('resize', resize);
resize();

const clock = new THREE.Clock();
renderer.setAnimationLoop(() => {
  const seconds = clock.getDelta();
  star.rotation.y += seconds * 0.7;
  planet.rotation.y += seconds * 2;
  joints.forEach((joint, i) => { joint.rotation.z = Math.sin(clock.elapsedTime * 1.3 + i * 0.5) * 0.55; });
  controls.update();
  renderer.render(scene, camera);
});
