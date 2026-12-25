import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
renderer.toneMapping = THREE.NeutralToneMapping;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(0, 3.4, 6.9);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 0.5, 0);
controls.enableDamping = true;

const sun = new THREE.DirectionalLight(0xffffff, 3);
sun.position.set(-5, 6, 3);
sun.castShadow = true;
scene.add(sun);

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}

const loader = new THREE.TextureLoader();
function bricks(color, repeat) {
  const [map, normalMap, orm] = ['', '_normal', '_orm'].map(kind => {
    const texture = loader.load(`bricks${kind}.png`);
    texture.wrapS = texture.wrapT = THREE.RepeatWrapping;
    texture.repeat.set(repeat, repeat);
    return texture;
  });
  map.colorSpace = THREE.SRGBColorSpace;
  return { color, map, normalMap, aoMap: orm, roughnessMap: orm, metalnessMap: orm, metalness: 1 };
}

const squares = new Uint8Array(256);
for (let i = 0; i < 256; i++) squares[i] = (Math.floor(i / 4) + Math.floor(i / 32)) % 2 === 0 ? 255 : 0;
const holes = new THREE.DataTexture(squares, 8, 8);
holes.colorSpace = THREE.SRGBColorSpace;
holes.wrapS = THREE.RepeatWrapping;
holes.needsUpdate = true;
const glowing = holes.clone();
glowing.repeat.set(3, 1);

const ball = new THREE.SphereGeometry(0.45, 48, 24);
for (let i = 0; i < 6; i++) {
  mesh(ball, { color: 0xc92a2a, roughness: i / 5 }, i * 1.1 - 2.75, 0.45, 1.6);
  mesh(ball, { color: 0xffc94d, roughness: i / 5, metalness: 1 }, i * 1.1 - 2.75, 0.45, 0.4);
}
mesh(new THREE.PlaneGeometry(30, 30), bricks(0xb0b0b0, 12)).rotation.x = -Math.PI / 2;
mesh(new THREE.SphereGeometry(0.7, 48, 24), { color: 0x80ccf2, transparent: true, opacity: 0.3, roughness: 0.05 }, 0, 0.7, -1.4);
mesh(new THREE.TorusGeometry(0.5, 0.15, 24, 64), { color: 0, emissive: 0x40c057, emissiveIntensity: 1.5, emissiveMap: glowing }, 2, 0.7, -1.4).rotation.x = 2.8;
mesh(new THREE.BoxGeometry(), { color: 0x9775fa, map: holes, alphaTest: 0.5, side: THREE.DoubleSide }, 3.7, 0.5, -1.4);
const box = mesh(new THREE.BoxGeometry(1.4, 1.4, 1.4), bricks(0xffffff, 1), -2, 0.7, -1.4);

addEventListener('keydown', event => {
  if (event.code === 'KeyT') renderer.toneMapping = renderer.toneMapping === THREE.NeutralToneMapping ? THREE.ACESFilmicToneMapping : THREE.NeutralToneMapping;
});

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
}
addEventListener('resize', resize);
resize();

const clock = new THREE.Clock();
renderer.setAnimationLoop(() => {
  box.rotation.y += clock.getDelta() * 0.5;
  controls.update();
  renderer.render(scene, camera);
});
