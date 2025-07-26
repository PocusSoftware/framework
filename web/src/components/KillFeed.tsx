import React, { useState, useEffect } from "react";
import { Card, CardContent } from "@/components/ui/card";
import { useNuiEvent } from "@/hooks/useNuiEvent";
import LibIcon from "@/components/LibIcon";

interface KillFeedEntry {
  id: string;
  killer: string;
  victim: string;
  weapon?: string;
  timestamp: number;
}

interface KillFeedProps {
  visible?: boolean;
}

const KillFeed: React.FC<KillFeedProps> = ({ visible = true }) => {
  const [kills, setKills] = useState<KillFeedEntry[]>([]);

  useNuiEvent<{ victim: string; killer: string }>("addKill", (killData) => {
    console.log("KillFeed received:", killData);
    const newKill: KillFeedEntry = {
      id: Math.random().toString(36).substr(2, 9),
      killer: killData.killer || "Unknown",
      victim: killData.victim || "Unknown",
      timestamp: Date.now(),
    };
    setKills((prev) => [newKill, ...prev.slice(0, 4)]);
  });

  useEffect(() => {
    const cleanup = () => {
      setKills((prev) =>
        prev.filter((kill) => Date.now() - kill.timestamp < 8000)
      );
    };
    const interval = setInterval(cleanup, 1000);
    return () => clearInterval(interval);
  }, []);

  if (!visible || kills.length === 0) return null;

  return (
    <div className="fixed top-4 right-4 z-50 space-y-2 max-w-sm">
      {kills.map((kill) => (
        <Card
          key={kill.id}
          className="border-0 bg-primary shadow-lg animate-in slide-in-from-right-2 duration-300"
        >
          <CardContent className="p-3">
            <div className="flex items-center justify-center space-x-2 text-primary-foreground">
              <span className="font-medium">{kill.killer}</span>
              <LibIcon icon="crosshairs" className="h-3 w-3" />
              <span className="font-medium">{kill.victim}</span>
            </div>
          </CardContent>
        </Card>
      ))}
    </div>
  );
};

export default KillFeed;
