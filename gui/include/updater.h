// SPDX-License-Identifier: LicenseRef-AGPL-3.0-only-OpenSSL

// In-app updates for Framelace: ask GitHub for the latest release, and on the
// user's click download the file for this platform, check it against the
// SHA-256 digest GitHub publishes for the asset, install it and reopen the app.

#ifndef FRAMELACE_UPDATER_H
#define FRAMELACE_UPDATER_H

#include <QCryptographicHash>
#include <QFile>
#include <QObject>
#include <QString>
#include <QUrl>

class QNetworkAccessManager;
class QNetworkReply;

class Updater : public QObject
{
    Q_OBJECT
    // idle | checking | available | downloading | installing | error
    Q_PROPERTY(QString state READ state NOTIFY changed)
    Q_PROPERTY(QString currentVersion READ currentVersion CONSTANT)
    Q_PROPERTY(QString latestVersion READ latestVersion NOTIFY changed)
    Q_PROPERTY(QString summary READ summary NOTIFY changed)
    Q_PROPERTY(double progress READ progress NOTIFY changed)
    Q_PROPERTY(QString errorString READ errorString NOTIFY changed)
    Q_PROPERTY(bool supported READ supported CONSTANT)

public:
    explicit Updater(QObject *parent = nullptr);

    QString state() const { return state_; }
    QString currentVersion() const;
    QString latestVersion() const { return latest_version; }
    QString summary() const { return summary_; }
    double progress() const { return progress_; }
    QString errorString() const { return error_string; }
    bool supported() const;

    Q_INVOKABLE void check();
    Q_INVOKABLE void install();
    Q_INVOKABLE void dismiss();

signals:
    void changed();

private:
    void setState(const QString &s);
    void fail(const QString &message);
    void onReleaseReply(QNetworkReply *reply);
    void onDownloadFinished();
    bool launchInstaller(const QString &file);

    QNetworkAccessManager *net;
    QNetworkReply *download = nullptr;
    QFile download_file;
    QCryptographicHash hash { QCryptographicHash::Sha256 };

    QString state_ = QStringLiteral("idle");
    QString latest_version;
    QString summary_;
    QString error_string;
    double progress_ = 0.0;

    QUrl asset_url;
    QString asset_name;
    QByteArray asset_sha256; // hex, lower case
};

#endif // FRAMELACE_UPDATER_H
