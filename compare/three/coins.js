import * as THREE from 'three';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(0, 15, 13);
camera.lookAt(0, 0, 0);

const sun = new THREE.DirectionalLight(0xffffff, 3);
sun.position.set(4, 8, 5);
sun.castShadow = true;
sun.shadow.camera.left = sun.shadow.camera.bottom = -12;
sun.shadow.camera.right = sun.shadow.camera.top = 12;
sun.shadow.mapSize.set(2048, 2048);
scene.add(sun);

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}

const picture = document.createElement('canvas');
picture.width = picture.height = 2;
const pen = picture.getContext('2d');
pen.fillStyle = '#5c9a4a';
pen.fillRect(0, 0, 2, 2);
pen.fillStyle = '#6cab57';
pen.fillRect(0, 0, 1, 1);
pen.fillRect(1, 1, 1, 1);
const map = new THREE.CanvasTexture(picture);
map.colorSpace = THREE.SRGBColorSpace;
map.magFilter = THREE.NearestFilter;
map.wrapS = map.wrapT = THREE.RepeatWrapping;
map.repeat.set(8, 8);
mesh(new THREE.BoxGeometry(16, 0.5, 16), { map }, 0, -0.25);

const ball = mesh(new THREE.SphereGeometry(0.5, 48, 24), { color: 0xe03131, roughness: 0.3 });
ball.add(new THREE.Mesh(new THREE.TorusGeometry(0.47, 0.06, 24, 64), new THREE.MeshStandardMaterial({ roughness: 0.3 })));
const disc = new THREE.CylinderGeometry(0.35, 0.35, 0.08, 48);
const coins = Array.from({ length: 12 }, () => mesh(disc, { color: 0xffc94d, roughness: 0.3, metalness: 0.4 }));

const words = document.createElement('div');
words.style = 'position: fixed; left: 16px; top: 12px; font: 16px sans-serif; color: white';
const again = document.createElement('button');
again.style = 'position: fixed; left: 16px; top: 44px';
again.textContent = 'Again';
document.body.append(words, again);

const speed = new THREE.Vector3();
let found;
function begin() {
  found = 0;
  speed.set(0, 0, 0);
  ball.position.set(0, 0.5, 0);
  coins.forEach((coin, i) => {
    const way = i * Math.PI * 2 / 12;
    const far = i % 2 === 0 ? 6 : 3.5;
    coin.position.set(Math.cos(way) * far, 0.6, Math.sin(way) * far);
    coin.scale.setScalar(1);
  });
  words.textContent = '0 of 12 coins';
}
again.addEventListener('click', begin);
begin();

const keys = {};
addEventListener('keydown', event => { keys[event.code] = 1; });
addEventListener('keyup', event => { keys[event.code] = 0; });
const axis = (less, more) => (keys[more] ?? 0) - (keys[less] ?? 0);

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
  const pad = navigator.getGamepads().find(one => one);
  speed.x += (axis('ArrowLeft', 'ArrowRight') + (pad?.axes[0] ?? 0)) * 22 * seconds;
  speed.z += (axis('ArrowUp', 'ArrowDown') + (pad?.axes[1] ?? 0)) * 22 * seconds;
  speed.multiplyScalar(1 - Math.min(1.6 * seconds, 1));
  const step = speed.clone().multiplyScalar(seconds);
  const next = ball.position.clone().add(step).clampScalar(-7.5, 7.5).setY(0.5);
  if (Math.abs(next.x) === 7.5) speed.x *= -1;
  if (Math.abs(next.z) === 7.5) speed.z *= -1;
  ball.position.copy(next);
  ball.rotateOnWorldAxis(new THREE.Vector3(step.z, 0, -step.x).normalize(), step.length() * 2);
  for (const coin of coins) {
    coin.rotation.set(Math.PI / 2, clock.elapsedTime * 2.5, 0, 'YXZ');
    if (coin.scale.x < 1) coin.scale.setScalar(Math.max(coin.scale.x - seconds / 0.3, 0));
    else if (coin.position.distanceTo(ball.position) < 0.75) {
      coin.scale.setScalar(0.99);
      pad?.vibrationActuator?.playEffect('dual-rumble', { strongMagnitude: 0.6, duration: 100 });
      found++;
      words.textContent = found === 12 ? 'All 12 coins!' : `${found} of 12 coins`;
    }
  }
  renderer.render(scene, camera);
});
