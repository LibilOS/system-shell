// Unión mínima entre QML y el núcleo en Rust. Sin lógica propia.
#include <LayerShellQt/Shell>
#include <LayerShellQt/Window>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>

#include "ensayo.h"

extern "C" {
void libilos_iniciar(void (*f)(void *, const char *), void *ctx);
void libilos_escritorio(void (*f)(void *, const char *), void *ctx);
void libilos_orden(const char *texto);
}

class Sistema : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool depura MEMBER depura CONSTANT)
    Q_PROPERTY(QString base MEMBER base CONSTANT)
public:
    Q_INVOKABLE void orden(const QVariantMap &m) {
        libilos_orden(QJsonDocument(QJsonObject::fromVariantMap(m)).toJson(QJsonDocument::Compact).constData());
    }
    // Coloca la ventana sobre la interfaz del sistema. Debe llamarse antes de mostrarla.
    Q_INVOKABLE void capa(QQuickWindow *w, const QString &sitio, int alto) {
        using L = LayerShellQt::Window;
        auto *l = L::get(w);
        l->setLayer(L::LayerOverlay);
        // En el banco de pruebas el espacio ya lo reserva phosh; en Debian lo reservan las barras.
        l->setExclusiveZone(base == QLatin1String("debian") && sitio != QLatin1String("todo") ? alto : -1);
        l->setKeyboardInteractivity(L::KeyboardInteractivityNone);
        l->setScope(QStringLiteral("libilos-") + sitio);
        L::Anchors a = L::Anchors(L::AnchorLeft) | L::AnchorRight;
        if (sitio != QLatin1String("abajo") && sitio != QLatin1String("teclado")) a |= L::AnchorTop;
        if (sitio != QLatin1String("arriba")) a |= L::AnchorBottom;
        l->setAnchors(a);
#ifdef CAPA_CON_MEDIDA
        l->setDesiredSize(QSize(0, sitio == QLatin1String("todo") ? 0 : alto));
#endif
        // En versiones anteriores la medida sale de la ventana y de sus anclas.
        if (alto > 0) w->setHeight(alto);
    }
    // Las capas del escritorio: fondo, barra de tareas y menú. El menú pide el teclado para buscar.
    Q_INVOKABLE void capaEscritorio(QQuickWindow *w, const QString &cual, int alto) {
        using L = LayerShellQt::Window;
        auto *l = L::get(w);
        const bool barra = cual == QLatin1String("barra"), fondo = cual == QLatin1String("fondo");
        l->setLayer(fondo ? L::LayerBackground : barra ? L::LayerTop : L::LayerOverlay);
        l->setExclusiveZone(barra ? alto : fondo ? -1 : 0);
        l->setKeyboardInteractivity(L::KeyboardInteractivityNone);
        l->setScope(QStringLiteral("libilos-escritorio-") + cual);
        L::Anchors a = L::Anchors(L::AnchorLeft) | L::AnchorRight | L::AnchorBottom;
        if (!barra) a |= L::AnchorTop;
        l->setAnchors(a);
#ifdef CAPA_CON_MEDIDA
        l->setDesiredSize(QSize(0, barra ? alto : 0));
#endif
        if (barra) w->setHeight(alto);
    }
    // Con el teléfono bloqueado, un teclado conectado no debe escribir en la app de debajo.
    Q_INVOKABLE void teclado(QQuickWindow *w, bool propio) {
        using L = LayerShellQt::Window;
        L::get(w)->setKeyboardInteractivity(propio ? L::KeyboardInteractivityExclusive : L::KeyboardInteractivityNone);
        w->requestUpdate();
    }
    // Limita los toques a una zona, para no bloquear la app de debajo. Sin alto, toda la ventana responde.
    Q_INVOKABLE void zona(QQuickWindow *w, int x, int y, int ancho, int alto) {
        w->setMask(alto > 0 ? QRegion(x, y, ancho, alto) : QRegion());
    }
    bool depura = qEnvironmentVariableIsSet("LIBILOS_DEPURA");
    // "debian" cuando LibilOS es la única interfaz del equipo.
    QString base = qEnvironmentVariable("LIBILOS_BASE");
    static void recibir(void *yo, const char *texto) {
        const QByteArray b(texto);
        // Llega desde otro hilo: se entrega en el de la interfaz.
        QMetaObject::invokeMethod(static_cast<Sistema *>(yo), [yo, b] {
            emit static_cast<Sistema *>(yo)->evento(QJsonDocument::fromJson(b).object().toVariantMap());
        }, Qt::QueuedConnection);
    }
signals:
    void evento(const QVariantMap &m);
};

int main(int argc, char **argv) {
    qputenv("QT_QPA_PLATFORM", "wayland");
    LayerShellQt::Shell::useLayerShell();
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("libilos-shell"));
    app.setDesktopFileName(QStringLiteral("org.libilos.Shell"));
    app.setQuitOnLastWindowClosed(false);
    const int f = QFontDatabase::addApplicationFont(QStringLiteral(":/fuentes/Gabarito.ttf"));
    if (f >= 0) app.setFont(QFont(QFontDatabase::applicationFontFamilies(f).value(0)));
    QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering);
    QQuickWindow::setDefaultAlphaBuffer(true);

    Sistema s;
    QQmlApplicationEngine e;
    e.rootContext()->setContextProperty(QStringLiteral("nucleo"), &s);
    // La barra de tareas del modo escritorio es otro proceso de este mismo programa.
    const bool escritorio = app.arguments().contains(QStringLiteral("--escritorio"));
    e.load(QUrl(escritorio ? QStringLiteral("qrc:/qml/Escritorio.qml") : QStringLiteral("qrc:/qml/Shell.qml")));
    if (e.rootObjects().isEmpty()) return 1;
    if (const auto r = qgetenv("LIBILOS_PRUEBA"); !r.isEmpty()) ensayo::servir(QString::fromUtf8(r), &s, [&s](const QVariantMap &m) { emit s.evento(m); });
    escritorio ? libilos_escritorio(&Sistema::recibir, &s) : libilos_iniciar(&Sistema::recibir, &s);
    const int r = app.exec();
    // Los hilos del núcleo no terminan solos; el proceso sí.
    _exit(r);
}
#include "main.moc"
