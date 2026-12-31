#
# harbour-shortqts spec
#
Name:       harbour-shortqts

Summary:    Turn scripts into GUI apps
Version:    0.1.0
Release:    1
Group:      Qt/Qt
License:    MIT
URL:        https://github.com/aaod/harbour-shortqts
Source0:    %{name}-%{version}.tar.bz2
Requires:   sailfishsilica-qt5 >= 0.10.9
BuildRequires:  pkgconfig(sailfishapp) >= 1.0.2
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires:  desktop-file-utils

%description
ShortQTs turns an existing shell script or binary into a SailfishOS GUI app:
an auto-built input form parsed from --help, a generated .desktop entry so the
launcher appears in the app grid and the Share menu, and a run page with live
terminal output.

%prep
%setup -q -n %{name}-%{version}

%build
%qmake5
make %{?_smp_mflags}

%install
rm -rf %{buildroot}
%qmake5_install

desktop-file-install --delete-original \
  --dir %{buildroot}%{_datadir}/applications \
   %{buildroot}%{_datadir}/applications/*.desktop

%files
%defattr(-,root,root,-)
%license LICENSE
%{_bindir}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
