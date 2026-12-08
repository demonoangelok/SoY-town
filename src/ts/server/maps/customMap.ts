import * as fs from 'fs';
import * as entities from '../../common/entities';
import { rect } from '../../common/rect';
import { TileType, MapType } from '../../common/interfaces';
import { createServerMap, deserializeMap } from '../serverMap';
import { World, goToMap } from '../world';
import { createSign } from '../controllerUtils';
import { ServerEntity } from '../serverInterfaces';
import { pathTo } from '../paths';

// The editor map is a large SoY world canvas. The saved 32x32 starter layout
// is loaded into the center so existing edits are not stranded in a corner.
const mapData = JSON.parse(fs.readFileSync(pathTo('src', 'maps', 'custom.json'), 'utf8'));

export function createCustomMap(world: World) {
	// 32x32 regions = 256x256 tiles.
	const map = createServerMap('custom', MapType.None, 32, 32, TileType.Grass);
	const centerX = Math.floor(map.width / 2);
	const centerY = Math.floor(map.height / 2);

	// Keep the previously saved editor layout, but place it around the spawn.
	deserializeMap(map, mapData, {
		offsetX: centerX - Math.floor(mapData.width / 2),
		offsetY: centerY - Math.floor(mapData.height / 2),
	});

	// The starting area occupies roughly 1% of the full map.
	map.spawnArea = rect(centerX - 12, centerY - 12, 24, 24);

	function add(entity: ServerEntity) {
		world.addEntity(entity, map);
	}

	// A simple landmark makes the way back to the main server easy to find.
	add(createSign(
		centerX, centerY - 3, 'вернуться на основную карту',
		(_, client) => goToMap(world, client, 'main', 'center'),
		entities.sign
	));

	// Small natural landmark around the spawn. The surrounding world stays
	// open for building and future SoY biome development.
	add(entities.tree1(centerX - 7, centerY - 5));
	add(entities.tree2(centerX + 7, centerY - 5));
	add(entities.flowerPatch1(centerX - 4, centerY + 2));
	add(entities.flowerPatch3(centerX + 4, centerY + 2));
	add(entities.largeLeafedBush1(centerX - 5, centerY + 6));
	add(entities.largeLeafedBush3(centerX + 5, centerY + 6));
	add(entities.crystals1(centerX, centerY + 8));

	return map;
}
