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
camera.position.set(3.1, 5.1, 8.5);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 0.7, 0);
controls.enableDamping = true;

const sun = new THREE.DirectionalLight(0xffffff, 3);
sun.position.set(-4, 7, 4);
sun.castShadow = true;
sun.shadow.camera.left = sun.shadow.camera.bottom = -8;
sun.shadow.camera.right = sun.shadow.camera.top = 8;
sun.shadow.mapSize.set(2048, 2048);
scene.add(sun);

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}
mesh(new THREE.PlaneGeometry(40, 40), { color: 0x868e96, roughness: 0.9 }).rotation.x = -Math.PI / 2;

const gem = new THREE.BufferGeometry();
const corners = [];
for (let i = 0; i < 4; i++) {
  const [a, b] = [i, i + 1].map(k => [Math.cos(k * Math.PI / 2) / 2, 0, Math.sin(k * Math.PI / 2) / 2]);
  corners.push(0, 0.8, 0, ...b, ...a, 0, -0.5, 0, ...a, ...b);
}
gem.setAttribute('position', new THREE.Float32BufferAttribute(corners, 3));
gem.computeVertexNormals();

const plane = new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2);
const shapes = [
  new THREE.BoxGeometry(), new THREE.SphereGeometry(0.6, 48, 24), new THREE.CylinderGeometry(0.5, 0.5, 1.2, 48), new THREE.ConeGeometry(0.6, 1.2, 48), new THREE.TorusGeometry(0.5, 0.18, 24, 64),
  new THREE.CapsuleGeometry(0.35, 0.6, 12, 48), new THREE.PlaneGeometry(), plane, gem,
].map((geometry, i) => mesh(geometry, { color: new THREE.Color().setHSL(i / 9, 0.8, 0.65), side: i === 6 || i === 7 ? THREE.DoubleSide : THREE.FrontSide }, i % 3 * 1.9 - 1.9, 1, Math.floor(i / 3) * 1.9 - 1.9));

const flat = new THREE.OrthographicCamera(-1, 1, 3.75, -3.75, 0.05, 500);
let isFlat = false;
addEventListener('keydown', event => { if (event.code === 'KeyF') isFlat = !isFlat; });

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
  flat.left = -3.75 * camera.aspect;
  flat.right = 3.75 * camera.aspect;
  flat.updateProjectionMatrix();
}
addEventListener('resize', resize);
resize();

const clock = new THREE.Clock();
renderer.setAnimationLoop(() => {
  const seconds = clock.getDelta();
  for (const shape of shapes) shape.rotation.y += seconds * 0.6;
  flat.position.copy(camera.position);
  flat.quaternion.copy(camera.quaternion);
  controls.update();
  renderer.render(scene, isFlat ? flat : camera);
});
