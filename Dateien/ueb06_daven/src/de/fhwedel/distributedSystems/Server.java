package de.fhwedel.distributedSystems;

import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.ObjectOutputStream;
import java.rmi.Remote;
import java.rmi.server.UnicastRemoteObject;

/**
 * RMI-Server (Aufgabe 1b): exportiert DataBaseImpl und schreibt den Stub in eine Datei.
 * Aufruf: java de.fhwedel.distributedSystems.Server [stubdatei] [port]
 * Der Prozess bleibt am Leben, weil das exportierte Objekt einen Nicht-Daemon-Thread haelt.
 */
public class Server {
    public static void main(String[] args) throws Exception {
        String stubFile = args.length > 0 ? args[0] : "database.stub";
        int port = args.length > 1 ? Integer.parseInt(args[1]) : 0; // 0 = beliebiger freier Port

        DataBaseImpl database = new DataBaseImpl();
        Remote stub = UnicastRemoteObject.exportObject(database, port);
        writeStubToFile(stubFile, stub);
        System.out.println("RMI server running, stub written to " + stubFile);
    }

    private static void writeStubToFile(String fileName, Remote stub)
            throws FileNotFoundException, IOException {
        FileOutputStream fos = new FileOutputStream(fileName);
        ObjectOutputStream out = new ObjectOutputStream(fos);
        out.writeObject(stub);
        out.close();
    }
}
