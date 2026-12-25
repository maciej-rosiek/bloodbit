const STORE = "files";
const AREA = `${location.pathname}|`;

const done = (request) => new Promise((then, stop) => {
    request.onsuccess = () => then(request.result);
    request.onerror = () => stop(request.error);
});

function open() {
    const request = indexedDB.open("bloodbit", 1);
    request.onupgradeneeded = () => request.result.createObjectStore(STORE);
    return done(request);
}

/// What the game of this page wrote before. A browser that keeps nothing (a private window) gives nothing.
export async function keptFiles() {
    try {
        const store = (await open()).transaction(STORE).objectStore(STORE);
        const mine = IDBKeyRange.bound(AREA, `${AREA}\uffff`);
        const [keys, values] = await Promise.all([done(store.getAllKeys(mine)), done(store.getAll(mine))]);
        return keys.map((key, i) => [key.slice(AREA.length), values[i]]);
    } catch (error) {
        console.log(`The browser keeps no saved games: ${error.message}`);
        return [];
    }
}

export async function keepFile(path, bytes) {
    try {
        await done((await open()).transaction(STORE, "readwrite").objectStore(STORE).put(bytes, AREA + path));
    } catch (error) {
        console.log(`The browser did not save the game: ${error.message}`);
    }
}
