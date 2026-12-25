import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { clone } from 'three/addons/utils/SkeletonUtils.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(2.3, 2.7, 6.3);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 0.6, 0);
controls.enableDamping = true;

const sun = new THREE.DirectionalLight(0xfff1dc, 4);
sun.position.set(-4, 7, 4);
sun.castShadow = true;
sun.shadow.camera.left = sun.shadow.camera.bottom = -8;
sun.shadow.camera.right = sun.shadow.camera.top = 8;
sun.shadow.mapSize.set(2048, 2048);
scene.add(sun);

const loader = new THREE.TextureLoader();
const [map, normalMap, orm] = ['', '_normal', '_orm'].map(kind => {
  const texture = loader.load(`bricks${kind}.png`);
  texture.wrapS = texture.wrapT = THREE.RepeatWrapping;
  texture.repeat.set(20, 20);
  return texture;
});
map.colorSpace = THREE.SRGBColorSpace;
const floor = new THREE.Mesh(new THREE.PlaneGeometry(60, 60), new THREE.MeshStandardMaterial({ map, normalMap, aoMap: orm, roughnessMap: orm }));
floor.rotation.x = -Math.PI / 2;
floor.receiveShadow = true;
scene.add(floor);

const { scene: model, animations } = await new GLTFLoader().loadAsync('knight.glb');
for (const name of ['1H_Sword_Offhand', '2H_Sword', 'Badge_Shield', 'Rectangle_Shield', 'Spike_Shield']) model.getObjectByName(name).visible = false;
model.traverse(part => { part.castShadow = part.receiveShadow = true; });
const mixers = [];
function knight() {
  const made = clone(model);
  scene.add(made);
  const mixer = new THREE.AnimationMixer(made);
  mixers.push(mixer);
  return { made, play: name => mixer.clipAction(THREE.AnimationClip.findByName(animations, name)).play(), mixer };
}
for (const [side, clip] of [[-1, 'Idle'], [1, 'Sit_Floor_Idle']]) {
  const friend = knight();
  friend.made.position.x = side * 0.9;
  friend.made.rotation.y = side * 0.3;
  friend.play(clip);
}
const first = knight();
const walk = first.play('Walking_A');
const run = first.play('Running_A');
const stroke = THREE.AnimationClip.findByName(animations, '1H_Melee_Attack_Slice_Diagonal').clone();
const chest = [];
model.getObjectByName('chest').traverse(bone => chest.push(bone.name));
stroke.tracks = stroke.tracks.filter(track => chest.includes(track.name.split('.')[0]));
const strike = first.mixer.clipAction(stroke).setLoop(THREE.LoopOnce);
let way = 0;
let next = 0.6;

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
  const haste = 0.5 - 0.5 * Math.cos(clock.elapsedTime * 0.7);
  way += THREE.MathUtils.lerp(1.1, 3, haste) / 3.2 * seconds;
  first.made.position.set(Math.cos(way) * 3.2, 0, -Math.sin(way) * 3.2);
  first.made.rotation.y = way + Math.PI;
  walk.weight = 1 - haste;
  run.weight = haste;
  if (clock.elapsedTime >= next) {
    next += 2.5;
    strike.reset().fadeIn(0.1).setEffectiveWeight(4).play();
  }
  for (const mixer of mixers) mixer.update(seconds);
  controls.update();
  renderer.render(scene, camera);
});
