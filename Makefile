CC=gcc
PACKAGE=ts2mpa
VERSION=0.3
CFLAGS=-g -Wall -DVERSION=$(VERSION)
LDFLAGS=



all: ts2mpa

ts2mpa: ts2mpa.o mpa_header.o
	$(CC) $(LDFLAGS) -o ts2mpa ts2mpa.o mpa_header.o

ts2mpa.o: ts2mpa.c ts2mpa.h mpa_header.h
	$(CC) $(CFLAGS) -c ts2mpa.c

mpa_header.o: mpa_header.c mpa_header.h
	$(CC) $(CFLAGS) -c mpa_header.c
  
clean:
	rm -f *.o ts2mpa
	
dist:
	distdir='$(PACKAGE)-$(VERSION)'; mkdir $$distdir || exit 1; \
	list=`git ls-files | grep -v '^\.git'`; for file in $$list; do \
		mkdir -p $$distdir/`dirname $$file` || exit 1; \
		cp -pR $$file $$distdir/$$file || exit 1; \
	done; \
	tar -zcf $$distdir.tar.gz $$distdir; \
	rm -fr $$distdir
	
	
.PHONY: all clean dist
