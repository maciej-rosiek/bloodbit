import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { GUI } from 'three/addons/libs/lil-gui.module.min.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(4.1, 3.7, 5);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0.7, 1.5, 0);
controls.enableDamping = true;

const sun = new THREE.DirectionalLight(0xffffff, 3);
sun.position.set(-4, 7, 4);
sun.castShadow = true;
sun.shadow.camera.left = sun.shadow.camera.bottom = -8;
sun.shadow.camera.right = sun.shadow.camera.top = 8;
sun.shadow.mapSize.set(2048, 2048);
scene.add(sun);

const floor = new THREE.Mesh(new THREE.PlaneGeometry(20, 20), new THREE.MeshStandardMaterial({ color: 0xdee2e6, roughness: 0.9 }));
floor.rotation.x = -Math.PI / 2;
floor.receiveShadow = true;
scene.add(floor);

const metal = new THREE.MeshStandardMaterial();
const rings = [0, 1, 2].map(i => {
  const ring = new THREE.Mesh(new THREE.TorusGeometry(1.2, 0.28, 24, 64), metal);
  ring.position.y = 1.7;
  ring.rotation.y = i * Math.PI / 3;
  ring.castShadow = ring.receiveShadow = true;
  scene.add(ring);
  return ring;
});

const wishes = { colour: 0.08, rough: 0.3, metal: 0.4, turn: true, name: '', chance: () => gui.controllers[1].setValue(clock.elapsedTime * 7.3 % 1) };
const gui = new GUI({ title: 'Rings' });
function paint() {
  metal.color.setHSL(wishes.colour, 0.85, 0.59);
  metal.roughness = wishes.rough;
  metal.metalness = wishes.metal;
}
gui.add(wishes, 'name').name('Give them a name').onChange(name => gui.title(name));
gui.add(wishes, 'colour', 0, 1).name('Colour').onChange(paint);
gui.add(wishes, 'rough', 0.05, 1).name('Rough').onChange(paint);
gui.add(wishes, 'metal', 0, 1).name('Metal').onChange(paint);
gui.add(wishes, 'turn').name('They turn');
gui.add(wishes, 'chance').name('By chance').domElement.title = 'Another colour';
paint();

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
  if (wishes.turn) for (const ring of rings) ring.rotation.y += seconds;
  controls.update();
  renderer.render(scene, camera);
});
