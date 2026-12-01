import { useEffect, useMemo, useState } from 'react'
import { convertFileSrc, installModpackVersion, openScreenshots, updateModpack } from '../ipc/commands'
import { keyMrModpack } from '../lib/installKeys'
import { runInstall } from '../state/installs'
import { closeModal, showToast, useUi } from '../state/ui'
import { uiConfirm } from '../state/confirm'
import { useScreens } from '../state/screens'
import { useModpackVersions } from '../state/modpack'
import { useProfiles } from '../state/profiles'
import { openImage } from '../components/ImageLightbox'
import { backdropClose } from '../lib/dismiss'
import { tx, useT } from '../i18n'

export function ScreenshotsOverlay() {
  const t = useT()
  const modal = useUi((s) => s.modals.shotOverlay)
  const { profile, paths } = useScreens()
  if (!modal.open) return null
  const close = () => closeModal('shotOverlay')
  return (
      <div
        id="shotOverlay"
        className={'modal-bg' + (modal.open ? ' open' : '') + (modal.vis ? ' vis' : '')}
        {...backdropClose(close)}
      >
        <div className="modal mw-xl" style={{ maxHeight: '88%' }}>
          <h3>{t('Скриншоты · {n}', { n: paths.length })}</h3>
          <div
            style={{
              display: 'grid',
              gridTemplateColumns: 'repeat(3,1fr)',
              gap: '8px',
              maxHeight: '60vh',
              overflow: 'auto',
              margin: '12px 0',
            }}
          >
            {paths.map((p) => (
              <img
                key={p}
                loading="lazy"
                src={convertFileSrc(p)}
                style={{
                  width: '100%',
                  aspectRatio: '16/9',
                  objectFit: 'cover',
                  borderRadius: '8px',
                  cursor: 'zoom-in',
                  background: 'var(--m-inset)',
                }}
                onClick={() => openImage(convertFileSrc(p), { path: p })}
              />
            ))}
          </div>
          <div style={{ display: 'flex', gap: '10px', justifyContent: 'space-between' }}>
            <button className="btn sm secondary" id="shotFolder" onClick={() => openScreenshots(profile)}>
              {t('Открыть папку')}
            </button>
            <button className="btn md secondary" id="shotClose" data-sound="close" onClick={close}>
              {t('Закрыть')}
            </button>
          </div>
        </div>
      </div>
  )
}

/** Numeric compare of Minecraft version names ("1.21.1" < "1.21.10"); snapshots sort by their leading numbers. */
function compareMc(a: string, b: string) {
  const pa = a.split(/[.\-]/).map((x) => parseInt(x, 10) || 0)
  const pb = b.split(/[.\-]/).map((x) => parseInt(x, 10) || 0)
  for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
    const d = (pa[i] || 0) - (pb[i] || 0)
    if (d) return d
  }
  return 0
}

export function ModpackVersionsOverlay() {
  const t = useT()
  const modal = useUi((s) => s.modals.mpOverlay)
  const { profile, slug, title, mode, curId, list, labels, setLabel } = useModpackVersions()
  const install = mode === 'install'
  const [mc, setMc] = useState('')
  const [chan, setChan] = useState('')
  useEffect(() => {
    setMc('')
    setChan('')
  }, [slug])
  const mcList = useMemo(() => {
    const set = new Set<string>()
    for (const v of list) for (const g of v.game_versions || []) set.add(g)
    return [...set].sort(compareMc).reverse()
  }, [list])
  const shown = list.filter((v) => (!mc || (v.game_versions || []).includes(mc)) && (!chan || v.type === chan))
  if (!modal.open) return null
  const close = () => closeModal('mpOverlay')
  return (
    <div
      id="mpOverlay"
      className={'modal-bg' + (modal.open ? ' open' : '') + (modal.vis ? ' vis' : '')}
      {...backdropClose(close)}
    >
      <div className="modal mw-lg" style={{ maxHeight: '88%' }}>
        <h3>{install ? t('Установить «{name}»', { name: title }) : t('Версии сборки')}</h3>
        <div className="sub">
          {install
            ? t('Выбери версию сборки — Minecraft, загрузчик и моды поставим сами. Запускать сразу не будем.')
            : t('Обнови до новой или откатись на старую — моды переустановятся, миры и конфиги останутся')}
        </div>
        {list.length > 1 ? (
          <div style={{ display: 'flex', gap: '8px', margin: '10px 0 0' }}>
            <select className="m-select-btn" value={mc} onChange={(e) => setMc(e.target.value)} aria-label={t('Minecraft version')}>
              <option value="">{t('All versions')}</option>
              {mcList.map((g) => (
                <option key={g} value={g}>
                  {g}
                </option>
              ))}
            </select>
            <select className="m-select-btn" value={chan} onChange={(e) => setChan(e.target.value)} aria-label={t('Channel')}>
              <option value="">{t('All channels')}</option>
              <option value="release">{t('Release')}</option>
              <option value="beta">{t('Beta')}</option>
              <option value="alpha">{t('Alpha')}</option>
            </select>
          </div>
        ) : null}
        <div style={{ maxHeight: '56vh', overflow: 'auto', margin: '12px 0' }}>
          {shown.length ? (
            shown.map((v) => {
              const cur = v.id === curId
              const ch = (v.changelog || '').slice(0, 240)
              return (
                <div
                  key={v.id}
                  className="mod-line"
                  style={{ alignItems: 'flex-start', flexDirection: 'column', gap: '4px', padding: '10px 12px' }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px', width: '100%' }}>
                    <b>{v.name || v.version_number || v.id}</b>
                    <span className="pill">{v.version_number || ''}</span>
                    <span className="pill">{v.type || ''}</span>
                    {cur ? <span className="pill acc">{t('текущая')}</span> : null}
                    <span style={{ flex: 1 }}></span>
                    {cur ? null : (
                      <button
                        className="btn sm secondary mp-apply"
                        data-vid={v.id}
                        onClick={async () => {
                          if (install) {
                            const started = runInstall({
                              key: keyMrModpack(slug),
                              title: title || slug,
                              run: () => installModpackVersion(slug, v.id),
                              onDone: (p) => {
                                close()
                                useProfiles.getState().setSelected(p.name)
                                void useProfiles.getState().refresh()
                                showToast(t('«{name}» установлена — жми «Играть»', { name: p.name }), 'ok', 'achievement')
                              },
                              onError: (er) => {
                                setLabel(v.id, t('Установить'))
                                showToast(t('Не вышло поставить: {error}', { error: tx(er) }), 'error')
                              },
                            })
                            if (started) setLabel(v.id, t('Ставим…'))
                            return
                          }
                          if (!(await uiConfirm(t('Переустановить сборку на эту версию? Моды заменятся.'), { confirmLabel: t('Переустановить') })))
                            return
                          const upd = runInstall({
                            key: keyMrModpack(slug, profile),
                            title: profile,
                            run: () => updateModpack(profile, v.id),
                            onDone: () => {
                              close()
                              void useProfiles.getState().refresh()
                              showToast(t('Сборка обновлена'))
                            },
                            onError: (er) => {
                              setLabel(v.id, t('Поставить'))
                              showToast('' + er, 'error')
                            },
                          })
                          if (upd) setLabel(v.id, t('Ставим…'))
                        }}
                      >
                        {labels[v.id] || (install ? t('Установить') : t('Поставить'))}
                      </button>
                    )}
                  </div>
                  <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: '6px', width: '100%', fontSize: '12px', color: 'var(--m-fg-subtle)' }}>
                    {(v.game_versions || []).slice(0, 4).map((g) => (
                      <span key={g} className="pill">
                        {g}
                      </span>
                    ))}
                    {(v.game_versions || []).length > 4 ? <span className="pill">+{(v.game_versions || []).length - 4}</span> : null}
                    {(v.loaders || []).map((l) => (
                      <span key={l} className="pill acc">
                        {l}
                      </span>
                    ))}
                    {v.date ? <span>{new Date(v.date).toLocaleDateString()}</span> : null}
                    {typeof v.downloads === 'number' ? <span>{t('{n} downloads', { n: v.downloads.toLocaleString() })}</span> : null}
                  </div>
                  {ch ? (
                    <div style={{ fontSize: '12px', color: 'var(--m-fg-subtle)', lineHeight: 1.5 }}>{ch}</div>
                  ) : null}
                </div>
              )
            })
          ) : (
            <p className="faint-note">{list.length ? t('No versions match these filters') : t('Версий не найдено')}</p>
          )}
        </div>
        <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
          <button className="btn md secondary" id="mpClose" data-sound="close" onClick={close}>
            {t('Закрыть')}
          </button>
        </div>
      </div>
    </div>
  )
}
