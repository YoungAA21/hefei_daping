const quantity = value => value == null || value === '' || !Number.isFinite(Number(value)) || Number(value) < 0 ? null : Math.floor(Number(value));

export function lineKey(line) {
    return String(line ?? '').trim().replace(/^高\s*(\d+)(?:产线)?$/, 'gao$1');
}

export function normalizeCollector(group) {
    const stations = group.points.map((station, index) => ({
        ...station,
        key: JSON.stringify([group.line, group.pcName, station.stationID, station.stationID == null ? index : null])
    }));
    const states = stations.map(({ swStatus, runStatus }) => {
        if (swStatus === false || runStatus === false) return false;
        return swStatus === true && runStatus === true ? true : null;
    });
    return {
        key: JSON.stringify([group.line, group.pcName]),
        apiLine: group.line,
        pcName: group.pcName,
        point: group.pcName || '未配置',
        stations,
        production: quantity(group.maxProduction),
        rejectionrate: quantity(group.allNgCount),
        status: states.includes(false) ? false : states.length > 0 && states.every(state => state === true) ? true : null
    };
}

export function normalizeLineInfo(data) {
    const lines = new Map();
    for (const group of data) {
        const line = lineKey(group.line);
        if (!lines.has(line)) lines.set(line, { line, points: [] });
        const row = lines.get(line);
        if ('pcName' in group || 'maxProduction' in group) {
            row.points.push(normalizeCollector(group));
        } else {
            // 旧接口以产线为单位返回统计。
            row.production = quantity(group.production);
            row.rejectionrate = quantity(group.rejectionrate);
            row.points.push(...group.points.map(point => ({
                ...point,
                key: JSON.stringify([group.line, point.point])
            })));
        }
    }
    return [...lines.values()].map(row => {
        // 产线卡片取产量最大的采集库，剔除数使用同一采集库的值。
        const selected = row.points.reduce((best, point) => {
            if (!point.apiLine || point.production == null) return best;
            if (!best || point.production > best.production ||
                (point.production === best.production && point.pcName && !best.pcName)) return point;
            return best;
        }, null);
        return selected ? {
            ...row,
            production: selected.production,
            rejectionrate: selected.rejectionrate,
            metricCollector: selected.point
        } : row;
    });
}
